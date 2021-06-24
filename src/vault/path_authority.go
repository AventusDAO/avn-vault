package main

import (
	"context"
	"fmt"
	"strings"
	"encoding/hex"

	"github.com/miguelmota/go-ethereum-hdwallet"
	"github.com/ethereum/go-ethereum/accounts"
	"github.com/hashicorp/vault/sdk/framework"
	"github.com/hashicorp/vault/sdk/logical"
)

const DerivationPath string = "m/44'/60'/0'/0/0" // always primary account

type AuthorityJSON struct {
	Address string `json:"address"`
	Mnemonic string `json:"mnemonic"`
}

func authorityPaths(b *PluginBackend) []*framework.Path {
	return []*framework.Path{
		{
			Pattern: QualifiedPath("authority/" + framework.GenericNameRegex("name")),
			HelpSynopsis: "Add an authority",
			HelpDescription: "Creates an authority account, storing the passed mnemonic seed phrase and returning the Ethereum address",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"mnemonic": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathAuthorityCreate,
				logical.ReadOperation: b.pathAuthorityRead,
			},
		},
		{
			Pattern: QualifiedPath("authority/" + framework.GenericNameRegex("name") + "/sign"),
			HelpSynopsis: "Sign a message",
			HelpDescription: "Signs the passed message with the authority account, returning the message, address, and signature",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"message": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathAuthoritySignMessage,
				logical.UpdateOperation: b.pathAuthoritySignMessage,
			},
		},
	}
}

func (b *PluginBackend) updateAuthority(ctx context.Context, req *logical.Request, name string, authorityJSON *AuthorityJSON) error {
	path := QualifiedPath(fmt.Sprintf("authority%s", name))

	entry, err := logical.StorageEntryJSON(path, authorityJSON)
	if err != nil {
		return err
	}

	err = req.Storage.Put(ctx, entry)
	if err != nil {
		return err
	}
	return nil
}

func readAuthority(ctx context.Context, req *logical.Request, name string) (*AuthorityJSON, error) {
	path := QualifiedPath(fmt.Sprintf("authority%s", name))

	entry, err := req.Storage.Get(ctx, path)
	if err != nil {
		return nil, err
	}

	if entry == nil {
		return nil, nil
	}

	var authorityJSON AuthorityJSON
	err = entry.DecodeJSON(&authorityJSON)

	if entry == nil {
		return nil, fmt.Errorf("failed to deserialize authority at %s", path)
	}
	return &authorityJSON, nil
}

func (b *PluginBackend) pathAuthorityCreate(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	mnemonic := data.Get("mnemonic").(string)

	if mnemonic == "" {
		return nil, fmt.Errorf("requires mnemonic")
	}

	wallet, err := hdwallet.NewFromMnemonic(mnemonic)
	if err != nil {
		return nil, err
	}

	path := hdwallet.MustParseDerivationPath(DerivationPath)

	account, err := wallet.Derive(path, true)
	if err != nil {
		return nil, err
	}

	address, err := wallet.AddressHex(account)
	if err != nil {
		return nil, err
	}

	authorityJSON := &AuthorityJSON{
		Address: address,
		Mnemonic: mnemonic,
	}

	err = b.updateAuthority(ctx, req, name, authorityJSON)
	if err != nil {
		return nil, err
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"address": address,
		},
	}, nil
}

func (b *PluginBackend) pathAuthorityRead(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	authorityJSON, err := readAuthority(ctx, req, name)

	if err != nil || authorityJSON == nil {
		return nil, fmt.Errorf("Error reading authority")
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"address": authorityJSON.Address,
		},
	}, nil
}

func (b *PluginBackend) pathAuthoritySignMessage(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	message := data.Get("message").(string)
	name := data.Get("name").(string)

	msgBytes, err := hex.DecodeString(strings.TrimPrefix(message, "0x"))
	if err != nil {
		return nil, err
	}

	msgHash := accounts.TextHash(msgBytes)

	authorityJSON, err := readAuthority(ctx, req, name)
	if err != nil {
		return nil, err
	}

	wallet, err := hdwallet.NewFromMnemonic(authorityJSON.Mnemonic)
	if err != nil {
		return nil, err
	}

	path := hdwallet.MustParseDerivationPath(DerivationPath)

	account,err := wallet.Derive(path, true)
	if err != nil {
		return nil, err
	}

	signature, err := wallet.SignHash(account, []byte(msgHash))
	if err != nil {
		return nil, err
	}

	sigHex := "0x"+hex.EncodeToString(signature)

	return &logical.Response{
		Data: map[string]interface{}{
			"message": message,
			"address": authorityJSON.Address,
			"signature": sigHex,
		},
	}, nil
}

package main

import (
	"context"
	"fmt"
	"os"
	"encoding/hex"

	"github.com/miguelmota/go-ethereum-hdwallet"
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
			Pattern: QualifiedPath("authority" + framework.GenericNameRegex("name")),
			HelpSynopsis: "Generates an authority account",
			HelpDescription: "Generates an authority account",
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
			Pattern: QualifiedPath("authority" + framework.GenericNameRegex("name") + "/sign"),
			HelpSynopsis: "Sign a message",
			HelpDescription: "Sign a message",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"message": {
					Type:        framework.TypeString,
					Description: "Message to sign",
				},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathAuthoritySignMessage,
				logical.UpdateOperation: b.pathAuthoritySignMessage,
			},
		},
	}
}

func (b *PluginBackend) updateAuthority(ctx context.Context, req *logical.Request, name string, accountJSON *AuthorityJSON) error {
	path := QualifiedPath(fmt.Sprintf("authority%s", name))

	entry, err := logical.StorageEntryJSON(path, accountJSON)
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

	var accountJSON AuthorityJSON
	err = entry.DecodeJSON(&accountJSON)

	if entry == nil {
		return nil, fmt.Errorf("failed to deserialize account at %s", path)
	}
	return &accountJSON, nil
}

func (b *PluginBackend) pathAuthorityCreate(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	mnemonic := data.Get("mnemonic").(string)

	if mnemonic == Empty {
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

	accountJSON := &AuthorityJSON{
		Address: address,
		Mnemonic: mnemonic,
	}

	err = b.updateAuthority(ctx, req, name, accountJSON)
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
	accountJSON, err := readAuthority(ctx, req, name)

	if err != nil || accountJSON == nil {
		return nil, fmt.Errorf("Error reading account")
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"address": accountJSON.Address,
		},
	}, nil
}

func (b *PluginBackend) pathAuthoritySignMessage(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	message := data.Get("message").(string)
	name := data.Get("name").(string)

	accountJSON, err := readAuthority(ctx, req, name)
	if err != nil {
		return nil, err
	}

	msg := []byte(message)
	wallet, err := hdwallet.NewFromMnemonic(accountJSON.mnemonic)
	if err != nil {
		return nil, err
	}

	path := hdwallet.MustParseDerivationPath(DerivationPath)

	account,err := wallet.Derive(path, true)
	if err != nil {
		return nil, err
	}

	signature, err := wallet.SignText(account, msg)
	if err != nil {
		return nil, err
	}

	sigHex := "0x"+hex.EncodeToString(signature)

	return &logical.Response{
		Data: map[string]interface{}{
			"message": message,
			"address": accountJSON.Address,
			"signature": sigHex,
		},
	}, nil
}

func pathExistenceCheck(ctx context.Context, req *logical.Request, data *framework.FieldData) (bool, error) {
	out, err := req.Storage.Get(ctx, req.Path)
	if err != nil {
		return false, fmt.Errorf("existence check failed: %v", err)
	}

	return out != nil, nil
}

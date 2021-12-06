package main

import (
	"context"
	"fmt"
	"strings"
	"encoding/hex"

	schnorrkel "github.com/ChainSafe/go-schnorrkel"
	"github.com/hashicorp/vault/sdk/framework"
	"github.com/hashicorp/vault/sdk/logical"
)

type UserJSON struct {
	PublicKey string `json:"publicKey"`
	PrivateKey [32]byte `json:"privateKey"`
	Seed string `json:"seed"`
}

func userPaths(b *PluginBackend) []*framework.Path {
	return []*framework.Path{
		{
			Pattern: QualifiedPath("user/" + framework.GenericNameRegex("name")),
			HelpSynopsis: "Generates a new user account",
			HelpDescription: "Generates a new sr25519 key pair for the named user, storing the private key and returning the public key",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathUserCreate,
				logical.ReadOperation: b.pathUserRead,
			},
		},
		{
			Pattern: QualifiedPath("user/set/" + framework.GenericNameRegex("name")),
			HelpSynopsis: "Sets a new user account",
			HelpDescription: "Generates the sr25519 key pair for the named user from the passed seed, returning the public key",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"seed": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathUserSet,
				logical.ReadOperation: b.pathUserRead,
			},
		},
		{
			Pattern: QualifiedPath("user/" + framework.GenericNameRegex("name") + "/sign"),
			HelpSynopsis: "Sign a message",
			HelpDescription: "Signs the passed message with the private key of the user, returning the message, public key, and signature",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"message": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathUserSignMessage,
				logical.UpdateOperation: b.pathUserSignMessage,
			},
		},
	}
}

func (b *PluginBackend) updateUser(ctx context.Context, req *logical.Request, name string, userJSON *UserJSON) error {
	path := QualifiedPath(fmt.Sprintf("user/%s", name))

	entry, err := logical.StorageEntryJSON(path, userJSON)
	if err != nil {
		return err
	}

	err = req.Storage.Put(ctx, entry)
	if err != nil {
		return err
	}
	return nil
}

func readUser(ctx context.Context, req *logical.Request, name string) (*UserJSON, error) {
	path := QualifiedPath(fmt.Sprintf("user/%s", name))

	entry, err := req.Storage.Get(ctx, path)
	if err != nil {
		return nil, err
	}

	if entry == nil {
		return nil, nil
	}

	var userJSON UserJSON
	err = entry.DecodeJSON(&userJSON)

	if entry == nil {
		return nil, fmt.Errorf("failed to deserialize user at %s", path)
	}
	return &userJSON, nil
}

func (b *PluginBackend) pathUserCreate(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)

	msc, err := schnorrkel.GenerateMiniSecretKey()
	if err != nil {
		return nil, err
	}

	pubEncoded := msc.Public().Encode()
	pubHex := "0x"+hex.EncodeToString(pubEncoded[:])

	seedEncoded := msc.Encode()
	seedHex := "0x"+hex.EncodeToString(seedEncoded[:])

	userJSON := &UserJSON{
		PublicKey: pubHex,
		PrivateKey: msc.ExpandEd25519().Encode(),
		Seed: seedHex,
	}

	err = b.updateUser(ctx, req, name, userJSON)
	if err != nil {
		return nil, err
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"publicKey": pubHex,
		},
	}, nil
}

func (b *PluginBackend) pathUserSet(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	seed := data.Get("seed").(string)

	seedBytes, err := hex.DecodeString(strings.TrimPrefix(seed, "0x"))
	if err != nil {
		return nil, err
	}

	var s [32]byte
	copy(s[:], seedBytes[:])

	miniSecretKey, err := schnorrkel.NewMiniSecretKeyFromRaw(s)
	if err != nil {
		return nil, err
	}

	priv := miniSecretKey.ExpandEd25519()

	pub, err := priv.Public()
	if err != nil {
		return nil, err
	}

	pubEncoded := pub.Encode()
	pubHex := "0x"+hex.EncodeToString(pubEncoded[:])

	userJSON := &UserJSON{
		PublicKey: pubHex,
		PrivateKey: priv.Encode(),
		Seed: seed,
	}

	err = b.updateUser(ctx, req, name, userJSON)
	if err != nil {
		return nil, err
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"publicKey": pubHex,
		},
	}, nil

}

func (b *PluginBackend) pathUserRead(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	userJSON, err := readUser(ctx, req, name)

	if err != nil || userJSON == nil {
		return nil, fmt.Errorf("Error reading user")
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"publicKey": userJSON.PublicKey,
			"privateKey": "0x"+hex.EncodeToString(userJSON.PrivateKey[:]),
			"seed": userJSON.Seed,
		},
	}, nil
}

func (b *PluginBackend) pathUserSignMessage(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	message := data.Get("message").(string)
	name := data.Get("name").(string)

	userJSON, err := readUser(ctx, req, name)
	if err != nil {
		return nil, err
	}

	msg, err := hex.DecodeString(strings.TrimPrefix(message, "0x"))
	if err != nil {
		return nil, err
	}
	var p [32]byte
	copy(p[:], userJSON.PrivateKey[:])
	secretKey := &schnorrkel.SecretKey{}
	secretKey.Decode(p)
	signingCtx := []byte("substrate")
	signingTranscript := schnorrkel.NewSigningContext(signingCtx, msg)
	sig, err := secretKey.Sign(signingTranscript)
	if err != nil {
		return nil, err
	}

	sigEncoded := sig.Encode()
	sigHex := "0x"+hex.EncodeToString(sigEncoded[:])

	return &logical.Response{
		Data: map[string]interface{}{
			"message": message,
			"publicKey": userJSON.PublicKey,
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

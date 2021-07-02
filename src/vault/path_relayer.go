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

type RelayerJSON struct {
	PublicKey string `json:"publicKey"`
	PrivateKey [32]byte `json:"privateKey"`
	Seed string `json:"seed"`
}

func relayerPaths(b *PluginBackend) []*framework.Path {
	return []*framework.Path{
		{
			Pattern: QualifiedPath("relayer/" + framework.GenericNameRegex("name")),
			HelpSynopsis: "Generates a new relayer account",
			HelpDescription: "Generates the sr25519 key pair for the named relayer from the passed seed, returning the public key",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"seed": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathRelayerCreate,
				logical.ReadOperation: b.pathRelayerRead,
			},
		},
		{
			Pattern: QualifiedPath("relayer/" + framework.GenericNameRegex("name") + "/sign"),
			HelpSynopsis: "Sign a message",
			HelpDescription: "Signs the passed message with the private key of the relayer, returning the message, public key, and signature",
			Fields: map[string]*framework.FieldSchema{
				"name": {Type: framework.TypeString},
				"message": {Type: framework.TypeString},
			},
			ExistenceCheck: pathExistenceCheck,
			Callbacks: map[logical.Operation]framework.OperationFunc{
				logical.CreateOperation: b.pathRelayerSignMessage,
				logical.UpdateOperation: b.pathRelayerSignMessage,
			},
		},
	}
}

func (b *PluginBackend) updateRelayer(ctx context.Context, req *logical.Request, name string, relayerJSON *RelayerJSON) error {
	path := QualifiedPath(fmt.Sprintf("relayer/%s", name))

	entry, err := logical.StorageEntryJSON(path, relayerJSON)
	if err != nil {
		return err
	}

	err = req.Storage.Put(ctx, entry)
	if err != nil {
		return err
	}
	return nil
}

func readRelayer(ctx context.Context, req *logical.Request, name string) (*RelayerJSON, error) {
	path := QualifiedPath(fmt.Sprintf("relayer/%s", name))

	entry, err := req.Storage.Get(ctx, path)
	if err != nil {
		return nil, err
	}

	if entry == nil {
		return nil, nil
	}

	var relayerJSON RelayerJSON
	err = entry.DecodeJSON(&relayerJSON)

	if entry == nil {
		return nil, fmt.Errorf("failed to deserialize relayer at %s", path)
	}
	return &relayerJSON, nil
}

func (b *PluginBackend) pathRelayerCreate(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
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

	relayerJSON := &RelayerJSON{
		PublicKey: pubHex,
		PrivateKey: priv.Encode(),
		Seed: seed,
	}

	err = b.updateRelayer(ctx, req, name, relayerJSON)
	if err != nil {
		return nil, err
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"publicKey": pubHex,
		},
	}, nil
}

func (b *PluginBackend) pathRelayerRead(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	name := data.Get("name").(string)
	relayerJSON, err := readRelayer(ctx, req, name)

	if err != nil || relayerJSON == nil {
		return nil, fmt.Errorf("Error reading relayer")
	}

	return &logical.Response{
		Data: map[string]interface{}{
			"publicKey": relayerJSON.PublicKey,
			"privateKey": "0x"+hex.EncodeToString(relayerJSON.PrivateKey[:]),
			"seed": relayerJSON.Seed,
		},
	}, nil
}

func (b *PluginBackend) pathRelayerSignMessage(ctx context.Context, req *logical.Request, data *framework.FieldData) (*logical.Response, error) {
	message := data.Get("message").(string)
	name := data.Get("name").(string)

	relayerJSON, err := readRelayer(ctx, req, name)
	if err != nil {
		return nil, err
	}

	msg, err := hex.DecodeString(strings.TrimPrefix(message, "0x"))
	if err != nil {
		return nil, err
	}
	var p [32]byte
	copy(p[:], relayerJSON.PrivateKey[:])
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
			"publicKey": relayerJSON.PublicKey,
			"signature": sigHex,
		},
	}, nil
}
package main

import (
	"fmt"
	"os"
	"strings"
	"encoding/hex"
	"github.com/miguelmota/go-ethereum-hdwallet"
	"github.com/ethereum/go-ethereum/accounts"
)

const DerivationPath string = "m/44'/60'/0'/0/0"

func main() {
	message := os.Args[1]
	messageBytes, _ := hex.DecodeString(strings.TrimPrefix(message, "0x"))
	messageHash := accounts.TextHash(messageBytes)
	mnemonic := "vehicle cycle cave thumb worry charge social flash mansion clerk film height"
	wallet, _ := hdwallet.NewFromMnemonic(mnemonic)
	path := hdwallet.MustParseDerivationPath(DerivationPath)
	account, _ := wallet.Derive(path, true)
	signature, _ := wallet.SignHash(account, []byte(messageHash))
	address, _ := wallet.AddressHex(account)
	fmt.Printf("\n%q %q %q\n", message, address, "0x"+hex.EncodeToString(signature))
}
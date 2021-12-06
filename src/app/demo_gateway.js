const Vault = require('./AvnVaultApp')
const config = require('./config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const {Keyring} = require('@polkadot/keyring');
const { u8aToHex } = require('@polkadot/util');
const colors = require('colors')
const fs = require('fs')

const user = {username : 'test_user'}
const message = '0xdec1a84d3e93f35556f863b71f74a3e025f2861cb5d3fb6edeb7ccdd3d39bb2b'

async function main() {
  console.log('\nCREATE A NEW AVN VAULT APP INSTANCE PASSING ROLE ID AND SECRET'.cyan, config.app_role_id.brightMagenta, config.app_secret_id.brightMagenta)
  const vault = new Vault(config.vault_api_url, config.app_role_id, config.app_secret_id)
  console.log(vault.baseURL)

  console.log('\nREGISTER NEW AVN USER - GENERATES INTERNAL KEYPAIR'.cyan, user.username.brightMagenta)
  const newUserPublicKey = await vault.createNewUser(user.username);
  console.log(newUserPublicKey)

  console.log('\nUSER SIGN USING USERNAME'.cyan, user.username.brightMagenta)
  data = await vault.userSign(message, user.username)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SR25519 SIGNATURE WITH POLKADOT UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log('\nGET USER SEED'.cyan, user.username.brightMagenta)
  const userSeed = await vault.getUserSeed(user.username);
  console.log(userSeed)

  const substrateUser = await substrateAccount(userSeed);
  console.log('\nCHECKING USER ACCOUNT SETUP'.cyan, user.username.brightMagenta, userSeed)
  console.log(`Substrate public key from seed: ${u8aToHex(substrateUser.publicKey)}`)
  console.log(`Vault generated public key: ${newUserPublicKey}`)

  if (u8aToHex(substrateUser.publicKey) !== newUserPublicKey) {
      console.log("User account setup check failed".red)
  } else {
    console.log("User account setup check passed".green)
  }

  console.log()
  process.exit(0);
}

function ecdsaVerify(_data) {
  if (accounts.recover(_data.message, _data.signature) === _data.address)
    return 'Verification Passed'
  else
    return 'Verification Failed'
}

async function sr25519Verify(_data) {
  await crypto.cryptoWaitReady()
  if ((await crypto.signatureVerify(_data.message, _data.signature, _data.publicKey)).isValid)
    return 'Verification Passed'
  else
    return 'Verification Failed'
}

async function substrateAccount(seed) {
    await crypto.cryptoWaitReady()
    const keyring = new Keyring({ type: 'sr25519' });
    return await keyring.addFromUri(seed);
}

if (require.main === module) main();
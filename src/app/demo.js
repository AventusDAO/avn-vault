const Vault = require('./AvnVaultApp')
const config = require('./config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const colors = require('colors')
const fs = require('fs')

const authority = {username : config.authority_username, password: config.authority_password}
const new_authority = {username : 'new_authority', password: '6789', mnemonic: 'session canyon member asset episode genius song distance frog palace auction debris'}
const relayer = {username : config.relayer_username, password: config.relayer_password}
const new_relayer = {username : 'new_relayer', password: '5555', seed: '0xa2b0200f9666b743402289ca4f7e79c9a4a52ce129365578521b0b75396bd242'}
const user = {username : 'test_user'}
const message = '0xdec1a84d3e93f35556f863b71f74a3e025f2861cb5d3fb6edeb7ccdd3d39bb2b'

async function main() {
  console.log('\nCREATE A NEW AVN VAULT APP INSTANCE PASSING ROLE ID AND SECRET'.cyan, config.app_role_id.brightMagenta, config.app_secret_id.brightMagenta)
  const vault = new Vault(config.vault_url, config.app_role_id, config.app_secret_id)
  console.log(vault.baseURL)


  console.log('\nATTEMPT TO SIGN PRIOR TO ANY AUTHORITY BEING SET'.cyan)
  try {
    await vault.authoritySign(message)
  } catch (error) {
    console.log(error.red)
  }

  console.log('\nATTEMPT TO SIGN PRIOR TO ANY RELAYER BEING SET'.cyan)
  try {
    await vault.relayerSign(message)
  } catch (error) {
    console.log(error.red)
  }

  console.log('\nSET AN EXISTING AUTHORITY USING THEIR USERNAME AND PASSWORD'.cyan, authority.username.brightMagenta, authority.password.brightMagenta)
  console.log(await vault.setAuthority(authority.username, authority.password))

  console.log('\nSIGN USING THE AUTHORITY'.cyan)
  let data = await vault.authoritySign(message)
  console.log('"%s" %s %s', data.message, data.address, data.signature)

  console.log('\nVERIFY THE ECDSA SIGNATURE WITH WEB3 UTILS'.cyan)
  console.log(ecdsaVerify(data).green)

  console.log('\nCREATE A NEW AUTHORITY PASSING USERNAME, PASSWORD AND SEED MNEMONIC'.cyan, new_authority.username.brightMagenta, new_authority.password.brightMagenta, new_authority.mnemonic.brightCyan)
  console.log(await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic))

  console.log('\nSET THE NEW AUTHORITY AND SIGN AND VERIFY'.cyan)
  console.log(await vault.setAuthority(new_authority.username, new_authority.password))
  data = await vault.authoritySign(message)
  console.log('"%s" %s %s', data.message, data.address, data.signature)
  console.log(ecdsaVerify(data).green)

  console.log('\nSET AN EXISTING RELAYER USING THEIR USERNAME AND PASSWORD'.cyan, relayer.username.brightMagenta, relayer.password.brightMagenta)
  console.log(await vault.setRelayer(relayer.username, relayer.password))

  console.log('\nSIGN USING THE RELAYER'.cyan)
  data = await vault.relayerSign(message)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SR25519 SIGNATURE WITH POLKADOT UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log('\nGET RELAYER SEED'.cyan, relayer.username.brightMagenta)
  console.log(await vault.getRelayerSeed())

  console.log('\nCREATE A NEW RELAYER PASSING USERNAME, PASSWORD AND SEED'.cyan, new_relayer.username.brightMagenta, new_relayer.password.brightMagenta, new_relayer.seed.brightCyan)
  console.log(await vault.createNewRelayer(new_relayer.username, new_relayer.password, new_relayer.seed))

  console.log('\nSET THE NEW RELAYER AND SIGN AND VERIFY'.cyan)
  const relayerPubKey = await vault.setRelayer(new_relayer.username, new_relayer.password)
  console.log(relayerPubKey)
  data = await vault.relayerSign(message)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log(`\nSigner public key: ${data.publicKey}`)
  console.log(`Relayer public key: ${relayerPubKey}`)
  console.log(`\nRelayer seed: ${new_relayer.seed}`)
  console.log(`Relayer seed (vault): ${await vault.getRelayerSeed()}`)

  console.log('\nREGISTER NEW AVN USER - GENERATES INTERNAL KEYPAIR'.cyan, user.username.brightMagenta)
  console.log(await vault.createNewUser(user.username))

  console.log('\nUSER SIGN USING USERNAME'.cyan, user.username.brightMagenta)
  data = await vault.userSign(message, user.username)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SR25519 SIGNATURE WITH POLKADOT UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log('\nGET USER PRIVATE KEY'.cyan, user.username.brightMagenta)
  console.log(await vault.getUserPrivateKey(user.username))

  console.log()
  process.exit(0);
}

function ecdsaVerify(_data) {
  if (accounts.recover(_data.message, _data.signature) == _data.address)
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

if (require.main === module) main();
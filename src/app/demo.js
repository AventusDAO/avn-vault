const Vault = require('./AvnVaultApp')
const config = require('../vault/settings/config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const colors = require('colors');
const fs = require('fs')
const jwt = require('jsonwebtoken')

const authority = {username : config.authority_username, password: config.authority_password}
const new_authority = {username : 'new_authority', password: '6789', mnemonic: 'session canyon member asset episode genius song distance frog palace auction debris'}
const user = {username : 'test_user'}
const avn_message = 'test message'
const eth_message = '0xdec1a84d3e93f35556f863b71f74a3e025f2861cb5d3fb6edeb7ccdd3d39bb2b'

async function main() {
  console.log('\nCREATE A NEW AVN VAULT APP INSTANCE PASSING ROLE ID AND SECRET'.cyan, config.app_role_id.brightMagenta, config.app_secret_id.brightMagenta)
  const vault = new Vault(config.vault_url, config.app_role_id, config.app_secret_id)
  console.log(vault.baseURL)


  console.log('\nATTEMPT TO SIGN PRIOR TO ANY AUTHORITY BEING SET'.cyan)
  try {
    await vault.authoritySign(eth_message)
  } catch (error) {
    console.log(error.red)
  }

  console.log('\nSET AN EXISTING AUTHORITY USING THEIR USERNAME AND PASSWORD'.cyan, authority.username.brightMagenta, authority.password.brightMagenta)
  console.log(await vault.setAuthority(authority.username, authority.password))

  console.log('\nSIGN USING THE AUTHORITY'.cyan)
  let data = await vault.authoritySign(eth_message)
  console.log('"%s" %s %s', data.message, data.address, data.signature)

  console.log('\nVERIFY THE ECDSA SIGNATURE WITH WEB3 UTILS'.cyan)
  console.log(ecdsaVerify(data).green)

  console.log('\nCREATE A NEW AUTHORITY PASSING USERNAME, PASSWORD AND SEED MNEMONIC'.cyan, new_authority.username.brightMagenta, new_authority.password.brightMagenta, new_authority.mnemonic.brightCyan)
  console.log(await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic))

  console.log('\nSET THE NEW AUTHORITY AND SIGN AND VERIFY'.cyan)
  console.log(await vault.setAuthority(new_authority.username, new_authority.password))
  data = await vault.authoritySign(eth_message)
  console.log('"%s" %s %s', data.message, data.address, data.signature)
  console.log(ecdsaVerify(data).green)

  console.log('\nREGISTER NEW AVN USER - GENERATES INTERNAL KEYPAIR'.cyan, user.username.brightMagenta)
  console.log('new user', await vault.createNewUser(user.username))

  const jwtoken = getJwt(user.username)
  console.log('\nUSER SIGN USING USERNAME AND AUTH0 JSON WEB TOKEN'.cyan, user.username.brightMagenta, jwtoken.slice(0,50).brightCyan+'...'.brightCyan)
  data = await vault.userSign(avn_message, user.username, jwtoken)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SR25519 SIGNATURE WITH POLKADOT UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log()
  process.exit(0);
}

function getJwt(_username) {
  const privateKey = fs.readFileSync('../vault/settings/jwt_privkey.pem')
  return jwt.sign({aud: config.vault_url, username: _username}, privateKey, {algorithm: 'RS256'});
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
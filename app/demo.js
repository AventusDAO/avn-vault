const Vault = require('./AvnVaultApp')
const config = require('../settings/config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const colors = require('colors');
const fs = require('fs')
const jwt = require('jsonwebtoken')

async function main() {
  console.log('\nCREATE A NEW AVN VAULT APP INSTANCE'.cyan)
  const vault = new Vault(config.url, config.role_id, config.secret_id)
  const authority = {username : config.authority_username, password: config.authority_password}
  const new_authority = {username : 'new_authority', password: '1234567', mnemonic: 'session canyon member asset episode genius song distance frog palace auction debris'}
  const user = {username : 'test_user'}
  const message = 'test message'

  console.log('\nATTEMPT TO SIGN PRIOR TO ANY AUTHORITY BEING SET'.cyan)
  try {
    await vault.authoritySign(message)
  } catch (error) {
    console.log(error.red)
  }

  console.log('\nSET AN EXISTING AUTHORITY VIA THEIR USERNAME AND PASSWORD'.cyan, authority.username.magenta, authority.password.magenta)
  console.log('authority', await vault.setAuthority(authority.username, authority.password))

  console.log('\nSIGN USING THE NOW SET AUTHORITY'.cyan)
  let data = await vault.authoritySign(message)
  console.log('ecdsa result: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\nVERIFY THE ETHEREUM SIGNATURE WITH WEB3'.cyan)
  console.log(ecdsaVerify(data).green)

  console.log('\nCREATE A NEW AUTHORITY WITH A SEED MNEMONIC'.cyan, new_authority.mnemonic.magenta)
  console.log('new authority', await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic))

  console.log('\nSIGN USING THE SET AUTHORITY'.cyan)
  data = await vault.authoritySign(message)
  console.log(ecdsaVerify(data).green)
  console.log('ecdsa result: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\nSET A NEW AUTHORITY AND SIGN AND VERIFY'.cyan)
  await vault.setAuthority(new_authority.username, new_authority.password)
  data = await vault.authoritySign(message)
  console.log('\necdsa result: "%s" %s %s', data.message, data.address, data.signature)
  console.log(ecdsaVerify(data))

  console.log('\nREGISTER A NEW AVN USER BY PASSING A USERNAME - THIS WILL GENERATE THEIR INTERNAL KEYPAIR'.cyan)
  console.log('new user', await vault.createNewUser(user.username))

  console.log('\nUSER SIGN VIA THEIR USERNAME AND AUTH0 JSON WEB TOKEN'.cyan, user.username.magenta)
  data = await vault.userSign(message, user.username, getJwt(user.username))
  console.log('sr25519 result: "%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SUBSTRATE SIGNATURE WITH POLKADOT CRYPTO UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log()
  process.exit(0);
}

function getJwt(_username) {
  const privateKey = fs.readFileSync('../settings/private.pem')
  return jwt.sign({aud: config.url, username: _username}, privateKey, {algorithm: 'RS256'});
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
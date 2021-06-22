const Vault = require('./AvnVaultApp')
const config = require('../settings/config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const fs = require('fs')
const jwt = require('jsonwebtoken')

async function main() {
  console.log('\n*** CREATING NEW VAULT APP INSTANCE ***')
  const vault = new Vault(config.url, config.role_id, config.secret_id)
  const authority = {username : config.authority_username, password: config.authority_password}

  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const new_authority = {username : 'new_authority', password: '1234567', mnemonic: mnemonic}
  const user = {username : 'test_user'}
  const message = 'test message'

  console.log('\n*** ATTEMPTING TO SIGN PRIOR TO AN AUTHORITY BEING SET ***')
  try {
    await vault.authoritySign(message)
  } catch (error) {
    console.log(error)
  }

  console.log('\n*** SET AN EXISTING AUTHORITY VIA THEIR USERNAME AND PASSWORD ***')
  await vault.setAuthority(authority.username, authority.password)

  console.log('\n*** SIGN USING THE SET AUTHORITY ***')
  let data = await vault.authoritySign(message)
  console.log('ecdsa result: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\n*** VERIFY THE ETHEREUM SIGNATURE WITH WEB3 ***')
  console.log(ecdsaVerify(data))

  console.log('\n*** CREATE A NEW AUTHORITY WITH A SEED MNEMONIC ***')
  console.log('new authority:', await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic))

  console.log('\n*** SIGN USING THE CURRENTLY SET AUTHORITY ***')
  data = await vault.authoritySign(message)
  console.log('ecdsa result: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\n*** SET A NEW AUTHORITY AND SIGN AND VERIFY ***')
  await vault.setAuthority(new_authority.username, new_authority.password)
  data = await vault.authoritySign(message)
  console.log('\necdsa result: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\n*** REGISTER A NEW AVN USER BY PASSING A USERNAME- THIS WILL GENERATE THEIR INTERNAL KEYPAIR ***')
  console.log('\nnew user:', await vault.createNewUser(user.username))

  console.log('\n*** USER SIGN VIA THEIR USERNAME AND AUTH0 JSON WEB TOKEN ***')
  data = await vault.userSign(message, user.username, getJwt(user.username))
  console.log('\nsr25519 result: "%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\n*** VERIFY THE SUBSTRATE SIGNATURE WITH POLKADOT CRYPTO UTILS ***')
  console.log(sr25519Verify(data))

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
  if ((await crypto.signatureVerify(data.message, data.signature, data.publicKey)).isValid)
    return 'Verification Passed'
  else
    return 'Verification Failed'
}

if (require.main === module) main();
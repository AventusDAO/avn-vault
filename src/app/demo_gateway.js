const Vault = require('./AvnVaultApp')
const config = require('./config.json')
const Accounts = require('web3-eth-accounts')
const accounts = new Accounts('ws://localhost:8546')
const crypto = require('@polkadot/util-crypto')
const {Keyring} = require('@polkadot/keyring');
const { u8aToHex } = require('@polkadot/util');
const colors = require('colors')

const user = {username : 'test_user'}
const new_user_with_seed = {username : 'test_user2', seed: '0x4079baf2bb5d89d8182e55ec2949469cbf8ca19486b54a3b603b728185c22b2b'}
const message = '0xdec1a84d3e93f35556f863b71f74a3e025f2861cb5d3fb6edeb7ccdd3d39bb2b'

async function main() {
  console.log('\nCREATE A NEW AVN VAULT APP INSTANCE PASSING ROLE ID AND SECRET'.cyan, config.app_role_id.brightMagenta, config.app_secret_id.brightMagenta)
  const vault = new Vault(config.vault_api_url, config.app_role_id, config.app_secret_id)
  console.log(vault.baseURL)

  console.log('\nATTEMPT TO SIGN PRIOR TO ANY USER BEING SET'.cyan)
  try {
    data = await vault.userSign(message, new_user_with_seed.username)
  } catch (error) {
    console.log(error.red)
  }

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

  //Setting new user from seed
  console.log('\nSET NEW AVN USER - DERIVES KEYPAIR FROM SEED'.cyan, new_user_with_seed.username.brightMagenta)
  const newUserFromSeedPublicKey = await vault.setNewUser(new_user_with_seed.username, new_user_with_seed.seed);
  console.log(newUserFromSeedPublicKey)

  console.log('\nUSER SIGN USING USERNAME'.cyan, new_user_with_seed.username.brightMagenta)
  data = await vault.userSign(message, new_user_with_seed.username)
  console.log('"%s" %s %s', data.message, data.publicKey, data.signature)

  console.log('\nVERIFY THE SR25519 SIGNATURE WITH POLKADOT UTILS'.cyan)
  console.log((await sr25519Verify(data)).green)

  console.log('\nGET USER SEED'.cyan, new_user_with_seed.username.brightMagenta)
  const user2Seed = await vault.getUserSeed(new_user_with_seed.username);
  console.log(user2Seed)

  const substrateUserFromSeed = await substrateAccount(user2Seed);
  console.log('\nCHECKING USER ACCOUNT SETUP'.cyan, new_user_with_seed.username.brightMagenta, user2Seed)
  console.log(`Substrate public key from seed: ${u8aToHex(substrateUserFromSeed.publicKey)}`)
  console.log(`Vault generated public key: ${newUserFromSeedPublicKey}`)

  if (u8aToHex(substrateUserFromSeed.publicKey) !== newUserFromSeedPublicKey) {
      console.log("User account setup (from seed) check failed".red)
  } else {
    console.log("User account setup (from seed) check passed".green)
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
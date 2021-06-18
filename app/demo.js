const Vault = require('./AvnVaultApp')
const config = require('../settings/config.json')
const fs = require('fs')
const jwt = require('jsonwebtoken')

async function main() {
  const vault = new Vault(config.url, config.role_id, config.secret_id)
  const authority = {username : config.authority_username, password: config.authority_password}

  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const new_authority = {username : 'new_authority', password: '1234567', mnemonic: mnemonic}
  const user = {username : 'test_user', password: '7654321'}
  const message = 'test message'

  try {
    await vault.authoritySign(message)
  } catch (error) {
    console.log(error)
  }

  await vault.setAuthority(authority.username, authority.password)
  let data = await vault.authoritySign(message)
  console.log('\necdsa: "%s" %s %s', data.message, data.address, data.signature)

  await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic)
  data = await vault.authoritySign(message)
  console.log('\necdsa: "%s" %s %s', data.message, data.address, data.signature)

  await vault.setAuthority(new_authority.username, new_authority.password)
  data = await vault.authoritySign(message)
  console.log('\necdsa: "%s" %s %s', data.message, data.address, data.signature)

  await vault.createNewUser(user.username)
  const privateKey = fs.readFileSync('../settings/private.pem')
  var token = jwt.sign({ aud: 'https://www.aventus.io/' }, privateKey, { algorithm: 'RS256' });
  data = await vault.userSign(message, user.username)
  console.log('\nsr25519: "%s" %s %s', data.message, data.publicKey, data.signature)

  process.exit(0);
}

if (require.main === module) main();
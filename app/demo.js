const Vault = require('./AvnVaultApp')
const config = require('../settings/config.json')
const fs = require('fs')
const jwt = require('jsonwebtoken')

async function main() {
  const vault = new Vault(config.url, config.role_id, config.secret_id)
  const authority = {username : config.authority_username, password: config.authority_password}

  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const new_authority = {username : 'new_authority', password: '1234567', mnemonic: mnemonic}
  const user = {username : 'test_user'}
  const message = 'test message'

  try {
    await vault.authoritySign(message)
  } catch (error) {
    console.log(error)
  }

  await vault.setAuthority(authority.username, authority.password)
  let data = await vault.authoritySign(message)
  console.log('\necdsa signature original authority: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\nnew authority:', await vault.createNewAuthority(new_authority.username, new_authority.password, new_authority.mnemonic))
  data = await vault.authoritySign(message)
  console.log('\necdsa signature original authority (still set): "%s" %s %s', data.message, data.address, data.signature)

  await vault.setAuthority(new_authority.username, new_authority.password)
  data = await vault.authoritySign(message)
  console.log('\necdsa signature new authority: "%s" %s %s', data.message, data.address, data.signature)

  console.log('\nnew user:', await vault.createNewUser(user.username))
  data = await vault.userSign(message, user.username, getJwt(user.username))
  console.log('\nsr25519 signature user: "%s" %s %s', data.message, data.publicKey, data.signature)

  process.exit(0);
}

function getJwt(_username) {
  const privateKey = fs.readFileSync('../settings/private.pem')
  return jwt.sign({aud: config.url, username: _username}, privateKey, {algorithm: 'RS256'});
}

if (require.main === module) main();
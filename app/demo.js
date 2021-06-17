const Vault = require('./avn-vault-app')
const config = require('./config.json')

async function main() {
  const vault = new Vault(config.vault_url, config.role_id, config.secret_id)
  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const authority = {username : 'test_authority', password: '1234567', mnemonic: mnemonic}
  const user = {username : 'test_user', password: '7654321'}
  const message = 'test message'

  await vault.createNewAuthority(authority.username, authority.password, authority.mnemonic)
  let data = await vault.authoritySign(message)
  console.log('\necdsa: "%s" %s %s', data.message, data.address, data.signature)

  await vault.createNewUser(user.username, user.password)
  data = await vault.userSign(message, user.username, user.password)
  console.log('\nsr25519: "%s" %s %s', data.message, data.publicKey, data.signature)

  process.exit(0);
}

if (require.main === module) main();
const Vault = require('./avn-vault-app')
const config = require('./config.json')

async function main() {
  const vault = new Vault(config.vault_url, config.role_id, config.secret_id)
  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const authority = {name : 'test_authority', pass: '1234567', mnemonic: mnemonic}
  const user = {name : 'test_user', pass: '7654321'}
  const message = 'test message'

  await vault.createAuthority(authority.name, authority.pass, authority.mnemonic)
  let data = await vault.authoritySign(authority.name, authority.pass, message)
  console.log('\necdsa: "%s" %s %s', data.message, data.address, data.signature)

  await vault.createUser(user.name, user.pass)
  data = await vault.userSign(user.name, user.pass, message)
  console.log('\nsr25519: "%s" %s %s', data.message, data.publicKey, data.signature)

  process.exit(0);
}

if (require.main === module) main();
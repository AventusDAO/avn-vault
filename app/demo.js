const app = require('./avn-vault-app');

async function main() {
  const mnemonic = 'session canyon member asset episode genius song distance frog palace auction debris'
  const authority = {name : 'test_authority', pass: '1234567', mnemonic: mnemonic}
  const user = {name : 'test_user', pass: '7654321'}
  const message = 'test message'

  await app.createAuthority(authority.name, authority.pass, authority.mnemonic)
  let data = await app.authoritySign(authority.name, authority.pass, message)
  console.log('\n"'+data.message+'"', '"'+data.address+'"', '"'+data.signature+'"\n')
  console.log("\n%s, %s, %s", data.message, data.address, data.signature)
  await app.createUser(user.name, user.pass)
  data = await app.userSign(user.name, user.pass, message)
  console.log('\n"'+data.message+'"', '"'+data.publicKey+'"', '"'+data.signature+'"\n')
  process.exit(0);
}

if (require.main === module) main();
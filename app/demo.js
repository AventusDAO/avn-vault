const app = require('./avn-vault-app');

async function main() {
  const authority = {name : 'test_authority', pass: '-GbQ9!TRCY',
      mnemomic: 'session canyon member asset episode genius song distance frog palace auction debris'}
  const user = {name : 'test_user', pass: '&MP7=Dt_!$'}
  const message = 'test message'

  console.log(await app.createAuthority(authority.name, authority.pass, authority.mnemomic))
  // console.log(await app.authoritySign(authority.name, authority.pass, message))
  // console.log(await app.createUser(user.name, user.pass))
  // console.log(await app.userSign(user.name, user.pass, message))

  process.exit(0);
}

if (require.main === module) main();
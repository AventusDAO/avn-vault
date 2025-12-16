// web3 v4 exports functions (e.g. recover) rather than a constructor.
const accounts = require('web3-eth-accounts')

function main() {
  const message = process.argv[2]
  const address = process.argv[3]
  const signature = process.argv[4]
  console.log(accounts.recover(message, signature))
  if (accounts.recover(message, signature) == address)
    console.log("\nVERIFICATION PASSED")
  else
    console.log("\nVERIFICATION FAILED")
}

if (require.main === module) main()
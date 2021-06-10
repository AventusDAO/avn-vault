### Verification Tool
```
npm install
```
Then cd into either `ecdsa` or `sr25519` and create a test message to sign (install Golang if required):
```
go run sign.go "test message"
```
Then append the output as arguments to:
```
node verify.js
```
or (if the above fails):
```
node -r esm verify.js
```
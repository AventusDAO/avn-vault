const axios = require('axios')

let vault_url, role_id, secret_id

function init(_vault_url, _role_id, _secret_id) {
  vault_url = _vault_url
  role_id = _role_id
  secret_id = _secret_id
}

async function post(_path, _data, _token) {
  const tokenReq = (typeof _token === 'undefined')
  const headers = {'Content-Type': 'application/json'}
  if (!tokenReq) {
    headers['X-Vault-Request'] = 'true'
    headers['X-Vault-Token'] = _token
  }
  const res = await axios({method: 'post', url: vault_url+_path, data: _data, headers: headers})
  return (tokenReq) ? res.data.auth.client_token : res.data.data
}

async function getAppToken() {
  const path = 'auth/approle/login'
  const data = {role_id: role_id, secret_id: secret_id}
  return await post(path, data)
}

async function getUserToken(_username, _password) {
  const path = 'auth/userpass/login/'+_username
  const data = {password: _password}
  return await post(path, data)
}

async function createAuthority(_authority, _password, _mnemonic) {
  let path = 'auth/userpass/users/'+_authority
  let data = {username: _authority, password: _password, policies: 'authority'}
  const token = await getAppToken()
  await post(path, data, token)
  path = 'avn-vault/authority/'+_authority
  data = {mnemonic: _mnemonic}
  return await post(path, data, token)
}

async function createUser(_username, _password) {
  let path = 'auth/userpass/users/'+_username
  let data = {username: _username, password: _password, policies: 'user'}
  const token = await getAppToken()
  await post(path, data, token)
  path = 'avn-vault/accounts/'+_username
  data = {name: _username}
  return await post(path, data, token)
}

async function authoritySign(_authority, _password, _message) {
  const path = 'avn-vault/authority/'+_authority+'/sign'
  const data = {message: _message}
  const token = await getUserToken(_authority, _password)
  return await post(path, data, token)
}

async function userSign(_username, _password, _message) {
  const path = 'avn-vault/accounts/'+_username+'/sign'
  const data = {name: _username, message: _message}
  const token = await getUserToken(_username, _password)
  return await post(path, data, token)
}

module.exports = {
  init,
  createAuthority,
  createUser,
  authoritySign,
  userSign,
}
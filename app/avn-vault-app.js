const axios = require('axios')
const config = require('./config.json')

const BASE_URL = 'http://127.0.0.1:8200/v1/'

async function getAppToken() {
  const data = {role_id: config.role_id, secret_id: config.secret_id}
  const res = await axios({
    method: 'post',
    url: BASE_URL + 'auth/approle/login',
    data: data,
    headers: {'Content-Type': 'application/json'}
  });

  return res.data.auth.client_token
}

async function getUserToken(_username, _password) {
  const data = {password: _password}
  const res = await axios({
    method: 'post',
    url: BASE_URL + 'auth/userpass/login/' + _username,
    data: data,
    headers: {'Content-Type': 'application/json'}
  });

  return res.data.auth.client_token
}

async function createAuthority(_authority, _password, _mnemonic) {
  const token = await getAppToken()

  let data = {username: _authority, password: _password, policies: 'authority'}
  await axios({
    method: 'post',
    url: BASE_URL + 'auth/userpass/users/' + _authority,
    data: data,
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  data = {mnemonic: _mnemonic}
  const res = await axios({
    method: 'post',
    url: BASE_URL + 'avn-vault/authority/' + _authority,
    data: data,
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  return res.data.data
}

async function authoritySign(_authority, _password, _message) {
  const token = await getUserToken(_authority, _password)

  const data = {message: _message}

  const res = await axios({
    method: 'post',
    url: BASE_URL + 'avn-vault/authority/' + _authority + '/sign',
    data: data,
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  return res.data.data
}

async function createUser(_username, _password) {
  const token = await getAppToken()

  let data = {username: _username, password: _password, policies: 'user'}
  await axios({
    method: 'post',
    url: BASE_URL + 'auth/userpass/users/' + _username,
    data: data,
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  const res = await axios({
    method: 'post',
    url: BASE_URL + 'avn-vault/accounts/' + _username,
    data: {name: _username},
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  return res.data.data
}

async function userSign(_username, _password, _message) {
  const token = await getUserToken(_username, _password)
  
  const data = {name: _username, message: _message}
  const res = await axios({
    method: 'post',
    url: BASE_URL + 'avn-vault/accounts/' + _username + '/sign',
    data: data,
    headers: {'Content-Type': 'application/json', 'X-Vault-Request': true, 'X-Vault-Token': token}
  });

  return res.data.data
}

module.exports = {
  getAppToken,
  createAuthority,
  authoritySign,
  createUser,
  userSign,
}
const axios = require('axios')

async function post(_url, _path, _data, _token) {
  const tokenReq = (typeof _token === 'undefined')
  const headers = {'Content-Type': 'application/json'}
  if (!tokenReq) {
    headers['X-Vault-Request'] = 'true'
    headers['X-Vault-Token'] = _token
  }
  const res = await axios({method: 'post', url: _url + _path, data: _data, headers: headers})
  return (tokenReq) ? res.data.auth.client_token : res.data.data
}

async function getAppToken(_url, _role_id, _secret_id) {
  const path = 'auth/approle/login'
  const data = {role_id: _role_id, secret_id: _secret_id}
  return await post(_url, path, data)
}

async function getUserToken(_url, _username, _password) {
  const path = 'auth/userpass/login/'+_username
  const data = {password: _password}
  return await post(_url, path, data)
}

module.exports = function(_url, _role_id, _secret_id) {
  this.url = _url
  this.role_id = _role_id
  this.secret_id = _secret_id

  this.createAuthority = async function(_authority, _password, _mnemonic) {
    let path = 'auth/userpass/users/'+_authority
    let data = {username: _authority, password: _password, policies: 'authority'}
    const token = await getAppToken(this.url, this.role_id, this.secret_id)
    await post(this.url, path, data, token)
    path = 'avn-vault/authority/'+_authority
    data = {mnemonic: _mnemonic}
    return await post(this.url, path, data, token)
  }

  this.createUser = async function(_username, _password) {
    let path = 'auth/userpass/users/'+_username
    let data = {username: _username, password: _password, policies: 'user'}
    const token = await getAppToken(this.url, this.role_id, this.secret_id)
    await post(this.url, path, data, token)
    path = 'avn-vault/accounts/'+_username
    data = {name: _username}
    return await post(this.url, path, data, token)
  }

  this.authoritySign = async function(_authority, _password, _message) {
    const path = 'avn-vault/authority/'+_authority+'/sign'
    const data = {message: _message}
    const token = await getUserToken(this.url, _authority, _password)
    return await post(this.url, path, data, token)
  }

  this.userSign = async function(_username, _password, _message) {
    const path = 'avn-vault/accounts/'+_username+'/sign'
    const data = {name: _username, message: _message}
    const token = await getUserToken(this.url, _username, _password)
    return await post(this.url, path, data, token)
  }
}
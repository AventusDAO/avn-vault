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

async function get(_url, _path, _token) {
  const headers = {'Content-Type': 'application/json', 'X-Vault-Token' : _token}
  try {
    await axios({method: 'get', url: _url + _path, headers: headers})
    return true
  } catch (err) {
    if (err.response.status == 404)
      return false
    else
      throw err
  }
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
  const ROLE_ID = _role_id
  const SECRET_ID = _secret_id
  let CORE_AUTHORITY = {username : '', password : ''}

  this.createNewAuthority = async function(_username, _password, _mnemonic) {
    const token = await getAppToken(this.url, ROLE_ID, SECRET_ID)

    if (CORE_AUTHORITY.username === '') {
      CORE_AUTHORITY.username = _username
      CORE_AUTHORITY.password = _password
    }

    let path = 'auth/userpass/users/'+_username
    const userExists = await get(this.url, path, token)
    if (!userExists) {
      let data = {username: _username, password: _password, policies: 'authority'}
      await post(this.url, path, data, token)
      path = 'avn-vault/authority/'+_username
      data = {mnemonic: _mnemonic}
      return await post(this.url, path, data, token)
    }
  }

  this.createNewUser = async function(_username, _password) {
    const token = await getAppToken(this.url, ROLE_ID, SECRET_ID)
    let path = 'auth/userpass/users/'+_username
    console.log(await get(this.url, path, token))
    let data = {username: _username, password: _password, policies: 'user'}
    await post(this.url, path, data, token)
    path = 'avn-vault/accounts/'+_username
    data = {name: _username}
    return await post(this.url, path, data, token)
  }

  this.authoritySign = async function(_message, _username, _password) {
    const username = _username || CORE_AUTHORITY.username
    const password = _password || CORE_AUTHORITY.password
    const path = 'avn-vault/authority/'+username+'/sign'
    const data = {message: _message}
    const token = await getUserToken(this.url, username, password)
    return await post(this.url, path, data, token)
  }

  this.userSign = async function(_message, _username, _password) {
    const path = 'avn-vault/accounts/'+_username+'/sign'
    const data = {name: _username, message: _message}
    const token = await getUserToken(this.url, _username, _password)
    return await post(this.url, path, data, token)
  }
}
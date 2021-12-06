const axios = require('axios')

async function post(_url, _data, _token) {
  const tokenReq = (typeof _token === 'undefined')
  const headers = {'Content-Type': 'application/json'}

  if (!tokenReq) {
    headers['X-Vault-Request'] = 'true'
    headers['X-Vault-Token'] = _token
  }

  try {
    const res = await axios({method: 'post', url: _url, data: _data, headers: headers})
    return (tokenReq) ? res.data.auth.client_token : res.data.data
  } catch (err) {
    if (err.response)
      throw new Error('vault - ' + err.response.data.errors.toString())
    else
      throw new Error('vault - cannot connect to ' + _url)
  }
}

async function get(_url, _token) {
  const headers = {'X-Vault-Token' : _token}

  try {
    return (await axios({method: 'get', url: _url, headers: headers})).data.data
  } catch (err) {
    if (err.response) {
        if (err.response.status == 404 || err.response.data.errors[0].includes('Error reading user'))
        return ''
      else
        throw new Error('vault - ' + err.response.data.errors.toString())
    } else
    throw new Error('vault - cannot connect to ' + _url)
  }
}

async function appLogin(_baseURL, _role_id, _secret_id) {
  const url = _baseURL + 'auth/approle/login'
  const data = {role_id: _role_id, secret_id: _secret_id}
  return await post(url, data)
}

async function userpassLogin(_baseURL, _username, _password) {
  const url = _baseURL + 'auth/userpass/login/' + _username
  const data = {password: _password}
  return await post(url, data)
}

module.exports = function(_baseURL, _role_id, _secret_id) {
  this.baseURL = _baseURL
  const ROLE_ID = _role_id
  const SECRET_ID = _secret_id
  let AUTHORITY = {username: '', password: '', set : false}
  let RELAYER = {username: '', password: '', set : false}

  this.setAuthority = async function(_username, _password) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const url = this.baseURL + 'avn-vault/authority/' + _username
    const res = await get(url, token)

    if (res === '') {
      throw 'Vault - authority does not exist'
    } else {
      AUTHORITY.username = _username
      AUTHORITY.password = _password
      AUTHORITY.set = true
      return res.address
    }
  }

  this.setRelayer = async function(_username, _password) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const url = this.baseURL + 'avn-vault/relayer/' + _username
    const res = await get(url, token)

    if (res === '') {
      throw 'Vault - relayer does not exist'
    } else {
      RELAYER.username = _username
      RELAYER.password = _password
      RELAYER.set = true
      return res.publicKey
    }
  }

  this.createNewAuthority = async function(_username, _password, _mnemonic) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)

    const usersUrl = this.baseURL + 'auth/userpass/users/' + _username
    const authorityUrl = this.baseURL + 'avn-vault/authority/' + _username
    const res = await get(usersUrl, token)

    if (res === '') {
      let data = {username: _username, password: _password, policies: 'authority'}
      await post(usersUrl, data, token)
      data = {mnemonic: _mnemonic}
      return (await post(authorityUrl, data, token)).address
    } else {
      return (await get(authorityUrl, token)).address
    }
  }

  this.createNewRelayer = async function(_username, _password, _seed) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)

    const usersUrl = this.baseURL + 'auth/userpass/users/' + _username
    const relayerUrl = this.baseURL + 'avn-vault/relayer/' + _username
    const res = await get(usersUrl, token)

    if (res === '') {
      let data = {username: _username, password: _password, policies: 'relayer'}
      await post(usersUrl, data, token)
      data = {seed: _seed}
      return (await post(relayerUrl, data, token)).publicKey
    } else {
      return (await get(relayerUrl, token)).publicKey
    }
  }

  this.createNewUser = async function(_username) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const userUrl = this.baseURL + 'avn-vault/user/' + _username
    const res = await get(userUrl, token)
    if (res === '') {
      data = {name: _username}
      return (await post(userUrl , data, token)).publicKey
    } else
      return res.publicKey
  }

  this.setNewUser = async function(_username, _seed) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const userUrl = this.baseURL + 'avn-vault/user/set/' + _username
    const res = await get(userUrl, token)
    if (res === '') {
      data = {name: _username, seed: _seed}
      return (await post(userUrl , data, token)).publicKey
    } else
      return res.publicKey
  }

  this.authoritySign = async function(_message) {
    if (!AUTHORITY.set) {
      throw 'Vault - call setAuthority to assign an authority'
    }

    const token = await userpassLogin(this.baseURL, AUTHORITY.username, AUTHORITY.password)
    const url = this.baseURL + 'avn-vault/authority/' + AUTHORITY.username + '/sign'
    const data = {message: _message}

    return await post(url, data, token)
  }

  this.relayerSign = async function(_message) {
    if (!RELAYER.set) {
      throw 'Vault - call setRelayer to assign a relayer'
    }

    const token = await userpassLogin(this.baseURL, RELAYER.username, RELAYER.password)
    const url = this.baseURL + 'avn-vault/relayer/' + RELAYER.username + '/sign'
    const data = {message: _message}

    return await post(url, data, token)
  }

  this.userSign = async function(_message, _username) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const url = this.baseURL + 'avn-vault/user/' + _username + '/sign'
    const data = {name: _username, message: _message}
    return await post(url, data, token)
  }

  this.getRelayerSeed = async function() {
    if (!RELAYER.set) {
      throw 'Vault - call setRelayer to assign a relayer'
    }

    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const url = this.baseURL + 'avn-vault/relayer/' + RELAYER.username
    return (await get(url, token)).seed
  }

  this.getUserSeed = async function(_username) {
    const token = await appLogin(this.baseURL, ROLE_ID, SECRET_ID)
    const url = this.baseURL + 'avn-vault/user/' + _username
    return (await get(url, token)).seed
  }
}
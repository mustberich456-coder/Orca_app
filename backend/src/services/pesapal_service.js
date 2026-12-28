const SANDBOX_URL = 'https://cybqa.pesapal.com/pesapalv3';
const LIVE_URL = 'https://pay.pesapal.com/v3';

function createPesapalService({
  env = process.env,
  fetchImpl = fetch,
} = {}) {
  const environment = env.PESAPAL_ENV || 'sandbox';
  const baseUrl = environment === 'live' ? LIVE_URL : SANDBOX_URL;
  let registeredIpnId;

  function configuration() {
    const required = [
      'PESAPAL_CONSUMER_KEY',
      'PESAPAL_CONSUMER_SECRET',
      'PESAPAL_CALLBACK_URL',
    ];
    const missing = required.filter((key) => !env[key]);
    if (!env.PESAPAL_IPN_ID && !env.PESAPAL_IPN_URL) {
      missing.push('PESAPAL_IPN_ID or PESAPAL_IPN_URL');
    }
    if (missing.length) {
      throw new Error(`Pesapal is not configured. Missing: ${missing.join(', ')}`);
    }
    if (!['sandbox', 'live'].includes(environment)) {
      throw new Error('PESAPAL_ENV must be "sandbox" or "live".');
    }
  }

  async function request(path, { token, method = 'GET', body } = {}) {
    const response = await fetchImpl(`${baseUrl}${path}`, {
      method,
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      ...(body ? { body: JSON.stringify(body) } : {}),
      signal: AbortSignal.timeout(15000),
    });
    const payload = await response.json();
    const pendingStatusCheck =
      path.includes('GetTransactionStatus') && Number(payload.status_code) === 0;
    if (!response.ok || (!pendingStatusCheck && payload.status && payload.status !== '200')) {
      const message = payload.error?.message || payload.message || 'Pesapal request failed';
      throw new Error(message);
    }
    return payload;
  }

  async function accessToken() {
    configuration();
    const result = await request('/api/Auth/RequestToken', {
      method: 'POST',
      body: {
        consumer_key: env.PESAPAL_CONSUMER_KEY,
        consumer_secret: env.PESAPAL_CONSUMER_SECRET,
      },
    });
    if (!result.token) throw new Error('Pesapal did not return an access token.');
    return result.token;
  }

  async function notificationId(token) {
    if (env.PESAPAL_IPN_ID) return env.PESAPAL_IPN_ID;
    if (registeredIpnId) return registeredIpnId;
    const result = await request('/api/URLSetup/RegisterIPN', {
      token,
      method: 'POST',
      body: {
        url: env.PESAPAL_IPN_URL,
        ipn_notification_type: 'GET',
      },
    });
    if (!result.ipn_id) throw new Error('Pesapal did not return an IPN registration ID.');
    registeredIpnId = result.ipn_id;
    return registeredIpnId;
  }

  async function createOrder({
    reference,
    amount,
    description,
    customer,
  }) {
    const token = await accessToken();
    const ipnId = await notificationId(token);
    const nameParts = String(customer.full_name || 'ORCA Customer')
      .trim()
      .split(/\s+/);
    const billingAddress = {
      country_code: env.PESAPAL_COUNTRY_CODE || 'TZ',
      first_name: nameParts.shift() || 'ORCA',
      last_name: nameParts.join(' ') || 'Customer',
    };
    if (customer.email) billingAddress.email_address = customer.email;
    if (customer.phone) billingAddress.phone_number = customer.phone;

    const result = await request('/api/Transactions/SubmitOrderRequest', {
      token,
      method: 'POST',
      body: {
        id: reference,
        currency: env.PESAPAL_CURRENCY || 'TZS',
        amount,
        description: description.slice(0, 100),
        callback_url: env.PESAPAL_CALLBACK_URL,
        notification_id: ipnId,
        billing_address: billingAddress,
      },
    });
    if (!result.order_tracking_id || !result.redirect_url) {
      throw new Error('Pesapal did not return a payment URL and tracking ID.');
    }
    return {
      trackingId: result.order_tracking_id,
      redirectUrl: result.redirect_url,
      currency: env.PESAPAL_CURRENCY || 'TZS',
    };
  }

  async function getOrderStatus(trackingId) {
    const token = await accessToken();
    const result = await request(
      `/api/Transactions/GetTransactionStatus?orderTrackingId=${encodeURIComponent(trackingId)}`,
      { token },
    );
    const statusCode = Number(result.status_code);
    const status = ({
      0: 'pending',
      1: 'completed',
      2: 'failed',
      3: 'reversed',
    })[statusCode];
    if (!status) {
      throw new Error(`Pesapal returned an unsupported status code: ${result.status_code}`);
    }
    return {
      status,
      description: result.payment_status_description || result.description || status,
      confirmationCode: result.confirmation_code || null,
      merchantReference: result.merchant_reference || null,
      amount: result.amount == null ? null : Number(result.amount),
      currency: result.currency || null,
    };
  }

  return { createOrder, getOrderStatus };
}

module.exports = { createPesapalService };

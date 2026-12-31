// What an SAP system hands to an HTTP service: a request and a response. Only the methods that the class
// calls are here. A new call in ABAP needs a new method in this file.
const text = (value) => new abap.types.String().set(value);

export class Request {
  constructor({ method, query, headers, body }) {
    this.method = method;
    this.query = query;
    this.headers = headers;
    this.body = body;
  }

  async if_web_http_request$get_method() {
    return text(this.method);
  }

  async if_web_http_request$get_form_field({ i_name }) {
    return text(this.query[i_name.get().toLowerCase()] ?? '');
  }

  async if_web_http_request$get_header_field({ i_name }) {
    return text(this.headers[i_name.get().toLowerCase()] ?? '');
  }

  async if_web_http_request$get_text() {
    return text(this.body);
  }
}

export class Response {
  status = 200;
  reason = 'OK';
  headers = {};
  body = '';
  compressed = false;

  async if_web_http_response$set_status({ i_code, i_reason }) {
    this.status = i_code.get();
    this.reason = i_reason?.get() ?? '';
  }

  async if_web_http_response$set_header_field({ i_name, i_value }) {
    this.headers[i_name.get().toLowerCase()] = i_value.get();
  }

  async if_web_http_response$set_header_fields({ i_fields }) {
    for (const field of i_fields.array()) {
      const { name, value } = field.get();
      this.headers[name.get().toLowerCase()] = value.get();
    }
  }

  async if_web_http_response$set_text({ i_text }) {
    this.body = i_text.get();
  }

  async if_web_http_response$set_compression() {
    this.compressed = true;
  }
}

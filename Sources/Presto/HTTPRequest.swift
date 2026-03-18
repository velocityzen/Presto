enum HTTPMethod {
    case get
    case post
    case put
    case patch
    case delete

    var token: String {
        switch self {
        case .get:
            return "GET"
        case .post:
            return "POST"
        case .put:
            return "PUT"
        case .patch:
            return "PATCH"
        case .delete:
            return "DELETE"
        }
    }
}

struct HTTPHeader {
    let name: String
    let value: String
}

struct HTTPRequest {
    let method: HTTPMethod
    let host: String
    let path: String
    let headers: [HTTPHeader]
    let body: String?

    init(
        method: HTTPMethod,
        host: String,
        path: String,
        headers: [HTTPHeader] = [],
        body: String? = nil
    ) {
        self.method = method
        self.host = host
        self.path = path.hasPrefix("/") ? path : "/" + path
        self.headers = headers
        self.body = body
    }

    static func json(
        method: HTTPMethod = .get,
        host: String,
        path: String,
        body: JSONValue? = nil,
        headers: [HTTPHeader] = []
    ) -> HTTPRequest {
        var requestHeaders = headers
        requestHeaders.append(HTTPHeader(name: "Accept", value: "application/json"))

        let encodedBody = body?.encoded()
        if encodedBody != nil {
            requestHeaders.append(HTTPHeader(name: "Content-Type", value: "application/json"))
        }

        return HTTPRequest(
            method: method,
            host: host,
            path: path,
            headers: requestHeaders,
            body: encodedBody
        )
    }

    func serialized() -> String {
        var output = method.token + " " + path + " HTTP/1.1\r\n"
        output += "Host: " + host + "\r\n"
        output += "Connection: close\r\n"

        for header in headers {
            output += header.name + ": " + header.value + "\r\n"
        }

        if let body {
            output += "Content-Length: " + String(body.utf8.count) + "\r\n"
            output += "\r\n"
            output += body
        } else {
            output += "\r\n"
        }

        return output
    }
}

extension WiFiConnectionState {
    func request(
        method: HTTPMethod,
        host: String,
        path: String,
        headers: [HTTPHeader] = [],
        body: String? = nil
    ) -> HTTPRequest? {
        guard requestReady else {
            return nil
        }

        return HTTPRequest(
            method: method,
            host: host,
            path: path,
            headers: headers,
            body: body
        )
    }

    func jsonRequest(
        method: HTTPMethod = .get,
        host: String,
        path: String,
        body: JSONValue? = nil,
        headers: [HTTPHeader] = []
    ) -> HTTPRequest? {
        guard requestReady else {
            return nil
        }

        return HTTPRequest.json(
            method: method,
            host: host,
            path: path,
            body: body,
            headers: headers
        )
    }
}

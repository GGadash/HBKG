import 'dart:io';

void main() async {
  final port = 5055;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('HBKG Live Studio serving at http://localhost:$port');

  await for (HttpRequest request in server) {
    var reqPath = request.uri.path;
    if (reqPath == '/') reqPath = '/index.html';

    var file = File('build/web$reqPath');
    if (!await file.exists()) {
      file = File('build/web/index.html');
    }

    final ext = file.path.split('.').last.toLowerCase();
    switch (ext) {
      case 'html':
        request.response.headers.contentType = ContentType.html;
        break;
      case 'js':
        request.response.headers.contentType = ContentType('application', 'javascript');
        break;
      case 'wasm':
        request.response.headers.contentType = ContentType('application', 'wasm');
        break;
      case 'json':
        request.response.headers.contentType = ContentType.json;
        break;
      case 'css':
        request.response.headers.contentType = ContentType('text', 'css');
        break;
      case 'png':
        request.response.headers.contentType = ContentType('image', 'png');
        break;
      case 'svg':
        request.response.headers.contentType = ContentType('image', 'svg+xml');
        break;
      default:
        request.response.headers.contentType = ContentType.binary;
    }

    // CORS headers for local preview
    request.response.headers.add('Access-Control-Allow-Origin', '*');
    request.response.headers.add('Cross-Origin-Opener-Policy', 'same-origin');
    request.response.headers.add('Cross-Origin-Embedder-Policy', 'credentialless');

    await file.openRead().pipe(request.response);
  }
}

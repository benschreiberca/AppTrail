"""Smoke test with an isolated transport. Never connect to the user's app."""
import json, os, subprocess, tempfile, socket, threading, pathlib
from contextlib import closing

with tempfile.TemporaryDirectory(dir='/tmp') as tmp:
    address = tmp + '/test.sock'
    with subprocess.Popen(['.build/mcp-test'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                          text=True,env={**os.environ,'BENTOCLEAN_TEST_SOCKET':address}) as client:
        def rpc(method, **params):
            client.stdin.write(json.dumps(dict(jsonrpc="2.0",method=method,params=params,id=7))+'\n')
            client.stdin.flush()
            res=json.loads(client.stdout.readline())
            assert res['jsonrpc']=='2.0' and res['id']==7
            return res
        def call(name, **kwargs):
            return rpc('tools/call',name=name,arguments=kwargs)
        assert rpc('initialize',protocolVersion='2025-11-25')['result']['protocolVersion']=='2025-11-25'
        client.stdin.write('{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
        tools=rpc('tools/list')['result']['tools']
        assert {t['name'] for t in tools} >= {'bentoclean_apps','bentoclean_scan','bentoclean_status','bentoclean_select','bentoclean_settings','bentoclean_request_trash','bentoclean_request_undo','bentoclean_request_open','bentoclean_refresh'}
        assert 'error' in call('arbitrary')
        assert call('bentoclean_apps')['result']['isError']
        with closing(socket.socket(socket.AF_UNIX)) as server:
            server.bind(address)
            server.listen()
            def stub():
                with closing(server.accept()[0]) as conn:
                    incoming=json.loads(conn.makefile().readline())
                    assert incoming['name']=='bentoclean_scan' and incoming['arguments']=={'bundleID':'org.example.fixture'}
                    conn.sendall(b'{"count":2}\n')
            worker = threading.Thread(target=stub,daemon=True)
            worker.start()
            assert json.loads(call('bentoclean_scan',bundleID='org.example.fixture')['result']['content'][0]['text'])=={'count':2}
            worker.join(2)
        client.stdin.close()
        assert client.wait(timeout=5)==0
print('PASS — MCP handshake, tool discovery, disabled access, unknown methods and local round trip')

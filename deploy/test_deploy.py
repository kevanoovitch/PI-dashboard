import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import subprocess

d = {}
exec(compile(Path(__file__).with_name('pi-deploy').read_text(),'pi-deploy','exec'),d)


class DeployTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        d['STATE'] = self.root
        d['PUBLIC'] = self.root/'public'
        d['PUBLIC'].mkdir()

    def test_update(self):
        repo = self.root/'PI-dashboard'
        repo.mkdir()
        src = self.root/'remote'
        git = ['git','-C',str(src)]
        src.mkdir()
        d['run'](*git,'init','-b','main')
        (src/'public').mkdir()
        real = d['run']
        def local(*args, **kwargs):
            return real(*(str(src) if str(a).startswith('git@github.com:') else a for a in args),**kwargs)
        with patch.dict(d,run=local):
            for value in ('one','two'):
                (src/'public/index.html').write_text(value)
                d['run'](*git,'add','.')
                d['run'](*git,'-c','user.name=test','-c','user.email=test@example.com','commit','-m',value)
                d['update']('PI-dashboard')
                d['update']('PI-dashboard')
                self.assertEqual((d['PUBLIC']/'index.html').read_text(),value)
            self.assertEqual((self.root/'public.pi-deploy-previous/index.html').read_text(),'one')

    def test_rollback(self):
        config = self.root/'compose.yaml'
        config.touch()
        labels = {'com.docker.compose.project.working_dir':str(self.root),
                  'com.docker.compose.project.config_files':str(config),
                  'com.docker.compose.project':'existing'}
        info = {'Config':{'Labels':labels,'Image':'example:latest'},'Image':'old',
                'NetworkSettings':{'Ports':{'8501/tcp':[{'HostIp':'127.0.0.1','HostPort':'8501'}]}}}
        calls = []
        def docker(*cmd,**kwargs):
            calls.append(cmd)
            return 'abc' if cmd[1]=='ps' else json.dumps([info])
        with patch.dict(d,run=docker), patch.dict(d,ready=unittest.mock.Mock(side_effect=[None,RuntimeError(),None])):
            with self.assertRaises(RuntimeError):
                d['container']('Expense-mindmap',self.root)
        self.assertEqual(calls[-2],('docker','tag','pi-deploy-expenses:previous','example:latest'))
        self.assertEqual(calls[-1],calls[-3])
if __name__ == "__main__": unittest.main()

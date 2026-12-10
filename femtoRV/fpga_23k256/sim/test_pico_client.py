"""Host tests for framing, trailing data, echo failures and repeated commands."""
import importlib.util,sys,types,unittest
from pathlib import Path
class Clock:
 now=0
clock=Clock()
class Pin:
 IN=0;PULL_UP=1
 def __init__(self,*args):pass
class Peer:
 def __init__(self):self.rx=bytearray();self.sent=bytearray();self.line=bytearray();self.bad=False;self.tail=False
 def any(self):return len(self.rx)
 def read(self,n=2048):data=bytes(self.rx[:n]);del self.rx[:n];return data
 def write(self,data):
  self.sent+=data
  for value in data:
   if self.bad and value==ord('8'):
    self.rx+=b'5';continue
   self.rx.append(value)
   if value==10:
    replies={b'12+3':b'= 15',b'85*15':b'= 1275',b'':b'ERR formato'}
    self.rx+=replies.get(bytes(self.line),b'ERR formato')+b'\n> '
    if self.tail:self.rx+=b'5'
    self.line.clear()
   else:self.line.append(value)
  return len(data)
peer=Peer()
spec=importlib.util.spec_from_file_location('client',Path(__file__).resolve().parents[1]/'pico_calculadora.py')
machine=types.ModuleType('machine');machine.Pin=Pin;machine.UART=lambda *a,**k:peer
# Keep CPython's actual time module; temporarily add MicroPython helpers.
import time
saved={k:getattr(time,k,None)for k in ('sleep_ms','ticks_ms','ticks_diff')}
time.sleep_ms=lambda n:setattr(clock,'now',clock.now+n)
time.ticks_ms=lambda:clock.now
time.ticks_diff=lambda a,b:a-b
sys.modules['machine']=machine
client=importlib.util.module_from_spec(spec);spec.loader.exec_module(client)
class Tests(unittest.TestCase):
 def setUp(self):
  global peer
  peer=Peer();client.uart=peer;client.recent.clear();clock.now=0
 def test_repeated_commands(self):
  for _ in range(3):
   self.assertEqual(client.calculate('12+3'),'= 15')
   self.assertEqual(client.calculate('85*15'),'= 1275')
  self.assertEqual(bytes(peer.sent),b'12+3\n85*15\n'*3)
 def test_pending_data_does_not_send_command(self):
  peer.rx+=b'5'
  with self.assertRaisesRegex(OSError,'pendiente'):client.calculate('85*15')
  self.assertEqual(bytes(peer.sent),b'')
 def test_wrong_echo_not_ignored(self):
  peer.bad=True
  with self.assertRaisesRegex(OSError,'TX=38 RX=35'):client.calculate('85*15')
  self.assertEqual(bytes(peer.sent),b'8')
 def test_tail_after_prompt_not_ignored(self):
  peer.tail=True
  with self.assertRaisesRegex(OSError,'despues del prompt'):client.calculate('12+3')
 def test_synchronization_then_commands(self):
  peer.rx+=b'Hola mundo\nCALC 23K256 IRQ\n> '
  self.assertTrue(client.synchronize().startswith(b'\nERR formato'))
  self.assertEqual(client.calculate('12+3'),'= 15')
 def test_sync_does_not_trust_old_prompt_without_lf_ack(self):
  peer.rx+=b'= 15\n> '
  self.assertEqual(client.synchronize(),b'\nERR formato\n> ')
  self.assertEqual(bytes(peer.sent),b'\n')
 def test_recover_from_partial_input(self):
  peer.line+=b'85';peer.rx+=b'5'
  client.synchronize()
  self.assertEqual(client.calculate('85*15'),'= 1275')
 def test_main_recovers_instead_of_exiting_on_echo_error(self):
  from unittest.mock import patch
  from contextlib import redirect_stdout
  import io
  peer.bad=True
  output=io.StringIO()
  with patch('builtins.input',side_effect=['12+3','85*15','salir']),redirect_stdout(output):
   client.main()
  self.assertIn('= 15',output.getvalue())
  self.assertIn('ERROR UART:',output.getvalue())
  self.assertIn('Prompt recuperado',output.getvalue())
if __name__=='__main__':unittest.main()

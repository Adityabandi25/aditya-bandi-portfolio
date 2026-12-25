"""Loopback-only exercise. Synthetic records. No credentials, SDK or payment network."""
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
order=dict(id='order_demo01',entity='order',amount=49900,currency='INR',receipt='exam_01',status='created')
payment=dict(id='pay_demo01',entity='payment',order_id=order['id'],amount=49900,currency='INR',captured=True,status='captured')
issued=False
class Handler(BaseHTTPRequestHandler):
 def reply(self,code,**payload):
  data=json.dumps(payload).encode()
  self.send_response(code);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
 def do_GET(self):
  if self.path=='/v1/payments/pay_demo01':return self.reply(200,**payment)
  return self.reply(404,error='unknown_payment')
 def do_POST(self):
  global issued
  try:
   size=int(self.headers.get('Content-Length','0'))
   if not 0<size<8192:raise ValueError
   p=json.loads(self.rfile.read(size))
   if not isinstance(p,dict):raise ValueError
  except ValueError:return self.reply(400,error='invalid_json')
  if self.path=='/v1/orders':
   if type(p.get('amount'))!=int or any(p.get(k)!=order[k] for k in ['amount','receipt','currency']):return self.reply(400,error='invalid_order')
   issued=False
   return self.reply(200,**order)
  if self.path!='/demo/reconcile':return self.reply(404,error='unknown_route')
  # A trusted payment fetch is represented by a fixture. Never expose this input in production.
  def result(code,reason):return self.reply(code,decision=reason,enrollments=int(issued))
  if any(type(p.get(k))!=type(v) for k,v in payment.items()) or p['status'] not in ['authorized','failed','captured'] or p['entity']!='payment':return result(400,'invalid_shape')
  if any(p[k]!=payment[k] for k in ['id','order_id','amount','currency']):return result(409,'review')
  if p['captured']!=(p['status']=='captured'):return result(409,'review')
  if issued:return result(200,'already_granted')
  if p['status']=='failed':return result(200,'retry')
  if not p['captured']:return result(202,'pending')
  issued=True
  return result(200,'granted')
if __name__=='__main__':HTTPServer(('127.0.0.1',8765),Handler).serve_forever()

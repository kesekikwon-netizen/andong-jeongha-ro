import sys,re
s=open(sys.argv[1],encoding='utf-8').read()
for n in sys.argv[2:]:
    m=re.search(r'\t\["'+re.escape(n)+r'"\] = \{.*?\n\t\},',s,re.S); print(re.sub(r'\s+',' ',m[0])[:620] if m else n+' -')

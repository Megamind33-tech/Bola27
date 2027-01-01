# python3 tools/whole.py app.apk : is every file in it that the scripts read for themselves?
import zipfile,glob,re,sys,os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))));n=set(zipfile.ZipFile(os.path.join(os.environ.get('FROM','.'),sys.argv[1])).namelist());s=''.join(open(f).read() for f in glob.glob('scripts/*.gd'))
raw=set(re.findall(r'(?:get_file_as_bytes|get_file_as_string|FileAccess\.open|Pic\.moves)\("res://([^"]*)"',s));want=set()
for r in raw:want|={r} if '%' not in r else set(glob.glob(re.sub(r'%\w','*',r)))
bad=[w for w in sorted(want) if 'assets/'+w not in n and 'assets/packed/'+w[7:].replace('/','+')+'.pk' not in n];print('whole:',len(want),'files read by the scripts are in it' if not bad else 'MISSING '+', '.join(bad));sys.exit(bool(bad))

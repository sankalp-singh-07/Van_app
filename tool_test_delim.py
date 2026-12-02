from googletrans import Translator
t=Translator()
tests=['__DELIM__','__973451__','__928374__','__XYZ__','__PH_0__','__ICU_PLURAL_0__','__SPLIT__']
for s in tests:
    for lang in ['de','fr','es','it','pt','ja','ko','zh-CN']:
        try:
            res=t.translate(s, src='en', dest=lang).text
            print(f'{s} -> {lang}: {res} {"OK" if res==s else "TRANSLATED"}')
        except Exception as e:
            print(e)
    print()

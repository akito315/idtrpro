extends RefCounted
# Commit choices only on a completed run. Every chapter also works out of order.
var line=""
var remaining=0.
var alternate=false

func say(text):
 line=text
 remaining=6.5

func begin(g):
 alternate=false
 var book=g.data.chapters
 match g.job:
  0:
   say("Arun　飯盒有兩層。上面係晚飯，下面係我媽拍嘅第一卷菲林。")
  1:
   if book.get("curry")=="mill":
    g.timer+=18.
    say("Meera　工場幫你沖好菲林。加多 18 秒，拍埋片尾嗰班街坊。")
   elif book.get("curry")=="express":
    g.itinerary[1]="mill"
    say("Meera　你上次飛過咗工場。今次要順路沖埋菲林，或者去加演。")
   else:say("Meera　男主角走咗。你頂一場，幫我爭取個街坊放映會。")
  2:
   if book.get("film")=="community":
    g.itinerary[3]="art"
    say("Arun　藝術中心肯借場。尾班車有唯一一卷拷貝，幫我攞返嚟。")
   else:say("Meera　製片想買斷條片。趕上尾班車，攞返唯一一卷拷貝。")
  3:
   if book.get("reel")=="public":
    g.itinerary[2]="tea"
    g.timer+=12.
    say("Arun　我媽見到自己個名上銀幕喇。去茶檔，我幫你爭取 12 秒。")
   elif book.get("reel")=="exclusive":
    g.itinerary[2]="one"
    say("製片　拷貝鎖咗喺辦公室。返 One BKC，今次輪到你上鏡。")
   else:say("Meera　今次係街頭追逐直播。你識路，定係班追兵識路？")
  4:
   if book.get("chase")=="market":
    g.itinerary[1]="bazaar"
    g.timer+=10.
    say("檔主　你上次引開班追兵，今次預早幫你執好貨。加 10 秒。")
   else:say("檔主　第一箱係戲院張凳，第二箱先係貨。記得要停定先落。")
  5:
   if book.get("parcel")=="extra":
    g.itinerary[1]="art"
    say("乘客　上次多送嗰箱係我嘅。載我去藝術中心，再趕尾班車。")
   else:say("乘客　我帶住個舊放映機，麻煩你慢慢煞車。")
  6:
   if book.get("fare")=="tea":
    g.timer+=9.
    say("乘客　多謝嗰杯茶。我幫你調早咗發車時間，多 9 秒環城。")
   else:say("Meera　沿途每一站都係外景。天黑前影埋最後一個鏡頭。")

func beat(g):
 if g.job==0 and g.stage==1:say("Arun　行捷徑就趕到開飯。經工場先可以沖埋菲林。")
 if g.job==1 and g.stage==1:say("Meera　加演嘅話，藝術中心肯借場畀我哋。")
 if g.job==2 and g.stage==3:say("Meera　交畀導演就公開放映。製片要獨家，街坊會睇唔到。")

func finish(g):
 var book=g.data.chapters
 match g.job:
  0:
   book.curry="express" if alternate else "mill"
   say("Arun　飯仲熱，菲林就要下次先沖。" if alternate else "Arun　菲林沖好喇。下場拍戲多 18 秒。")
  1:
   book.film="community" if g.detour else "studio"
   say("Meera　借到場！攞返膠卷就嚟藝術中心。" if g.detour else "Meera　戲拍完喇。下一站要去 One BKC 傾版權。")
  2:
   g.data.deal=alternate
   book.reel="exclusive" if alternate else "public"
   say("製片　街坊場取消。下次嚟 One BKC 搵我。" if alternate else "Arun　片尾第一行係我媽個名。下次追逐經茶檔，我幫你。")
  3:book.chase="market" if g.detour else "run"
  4:book.parcel="extra" if g.detour else "direct"
  5:book.fare="tea" if g.itinerary[1]=="tea" else "station"
  6:book.lap="water" if g.detour else "city"
 g.atlas.changes=true

func journal(g):
 var book=g.data.chapters
 if book.is_empty():return "街坊放映會　由《一滴不漏》開始，或者自由揀章節"
 var state=[]
 for key in ["curry","film","reel"]:
  var label={"express":"熱飯直送","mill":"沖好菲林","community":"借到場","studio":"片廠拍攝","exclusive":"獨家買斷","public":"街坊公映"}.get(book.get(key,""),"—")
  state.append(label)
 return "街坊放映會　"+"　／　".join(state)+"　　 已完成 %d / 7 段行程"%book.size()

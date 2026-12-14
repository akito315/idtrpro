extends RefCounted
# Only model 0 is the unnamed tourist. IDs index Blender's authored outfits.
const LOCALS=[
 [24,"school",2.,-.56,"phone"],[25,"sion",3.55,-.83,"idle"],[26,"one",-2.,-.25,"phone"],
 [5,"kala",-.62,-4.,"counter"],[8,"kala",.62,-4.,"evade"],
 [10,"station",-3.,1.,"point"],[1,"bkc",2.,1.,"idle"],
 [3,"bkc",3.1,1.25,"idle"],[11,"one",1.,2.,"phone"],
 [4,"mill",2.,1.,"stretch"],[6,"tea",-3.,1.,"crouch"],
 [13,"bazaar",3.,.5,"bow"],[12,"gate",3.,.5,"stretch"]]
const KALA=[20,13,21,2,12,4]
const GHATS=[14,15,16,17,22]
const NODES=["bkc","one","bazaar","mill","station","kala","tea","gate","school","sion","post"]
const LABELS=["BKC 宴會","商務區","達拉維市集","工場","Sion 車站","Kala 廣場","茶檔","嘟嘟車站","學校","Sion 診站","巡邏路口","恒河河壇"]
static func roles(k):
 match k:
  "school":return [24,18,2,21]
  "bkc","art","plaza","studio":return [1,3,11,18,19]
  "one","embassy","north","turn","garden","avenue","kor","kurla","mall","top","bandra":return [11,18,19,26]
  "station","rail","sion","old","mid","hill","fort":return [2,18,20,21]
  "mill","works","dock","yard","sewri","d","stops":return [4,20,12]
  "kala","film":return KALA
  "bazaar","tea","post","gate","dairy":return [2,13,20,21,12]
  _:return [2,20,21]
static func idle(role):
 match role:
  1,3,13,17:return "bow"
  2,15,19,21:return "wave"
  4,12,14:return "stretch"
  11,18,20:return "phone"
  _:return "point"

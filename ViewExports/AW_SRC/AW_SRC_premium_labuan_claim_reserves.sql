
CREATE VIEW premium_labuan.claim_reserves

AS
 SELECT claim , clitem , clmant , cpc_cd , entdat , entid , enttim , SUM(res)res , trndat , relid , reldat , reltim 
 FROM premium_labuan.clm131 
 GROUP BY claim , clitem , clmant , cpc_cd , entdat , entid , enttim ,trndat , relid , reldat , reltim 



CREATE VIEW premium_singapore.claim_reserves

AS
 SELECT claim , clitem , clmant , cpc_cd , entdat , entid , enttim , SUM(res)res , sum(res_r)res_r, trndat , relid , reldat , reltim 
 FROM premium_singapore.clm131 
 GROUP BY claim , clitem , clmant , cpc_cd , entdat , entid , enttim ,trndat , relid , reldat , reltim 


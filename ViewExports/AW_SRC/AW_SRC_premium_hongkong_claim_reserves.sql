
CREATE VIEW premium_hongkong.claim_reserves

AS
 SELECT claim , clitem , clmant , cpc_cd , entdat , entid , enttim , SUM(res)res , sum(res_r)res_r, trndat 
 FROM premium_hongkong.clm131 
 GROUP BY claim , clitem , clmant , cpc_cd , entdat , entid , enttim ,trndat





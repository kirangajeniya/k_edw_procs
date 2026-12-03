
CREATE VIEW [premium_hongkong].[RI_res] 

AS
SELECT claim , SUM(risi_p)ri_per FROM premium_hongkong.clm300
GROUP BY claim   




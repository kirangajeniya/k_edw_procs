
CREATE VIEW premium_singapore.cat_claims 

AS
(SELECT premium_singapore.clm100.claim,
       SUBSTRING(premium_singapore.clm100.sval20, CHARINDEX('062', premium_singapore.clm100.styp20, 1), 4) AS sval
FROM premium_singapore.clm100
WHERE CHARINDEX('062', premium_singapore.clm100.styp20) >= 1
      AND SUBSTRING(premium_singapore.clm100.sval20, CHARINDEX('062', premium_singapore.clm100.styp20, 1), 4) <> '0001'
                  );

 




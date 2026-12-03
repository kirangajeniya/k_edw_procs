
CREATE VIEW premium_labuan.cat_claims 

AS
( SELECT  premium_labuan.clm100.claim ,
                            SUBSTRING(premium_labuan.clm100.sval20,
                                      CHARINDEX('062', premium_labuan.clm100.styp20,1), 4) AS sval
                    FROM    premium_labuan.clm100
                    WHERE   CHARINDEX('062', premium_labuan.clm100.styp20) >= 1
                            AND SUBSTRING(premium_labuan.clm100.sval20,
                                          CHARINDEX('062',
                                                    premium_labuan.clm100.styp20, 1),
                                          4) <> '0001'
                  )
 

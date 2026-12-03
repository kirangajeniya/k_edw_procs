
CREATE VIEW premium_hongkong.cat_claims 

AS
( SELECT  premium_hongkong.clm100.claim ,
                            SUBSTRING(premium_hongkong.clm100.sval20,
                                      CHARINDEX('C002', premium_hongkong.clm100.styp20,1), 4) AS sval
                    FROM    premium_hongkong.clm100
                    WHERE   CHARINDEX('C002', premium_hongkong.clm100.styp20) >= 1
                            AND SUBSTRING(premium_hongkong.clm100.sval20,
                                          CHARINDEX('C002',
                                                    premium_hongkong.clm100.styp20, 1),
                                          4) <> '0001'
                  )
 






create view premium_hongkong.riflag

AS

  select p.policy , CASE WHEN p.policy NOT IN (
                          SELECT DISTINCT
                                    ri_out.policy
                          FROM      premium_hongkong.uwm100 p
                                    INNER JOIN premium_hongkong.uwm200 ri_out ON ri_out.policy = p.policy AND ri_out.endcnt = p.endcnt
                                                              AND ri_out.rencnt = p.rencnt )
                     THEN '1'
                     ELSE '2'

  END AS InwardOutwardCode from premium_hongkong.uwm100 p







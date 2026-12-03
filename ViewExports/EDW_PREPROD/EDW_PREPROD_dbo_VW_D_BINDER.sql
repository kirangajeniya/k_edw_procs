
CREATE VIEW [dbo].[VW_D_BINDER]
AS

                  WITH  LOOKUP_BINDER
                          AS ( SELECT LOOKUP_BINDER.policynumber ,
                                      LOOKUP_BINDER.policytype ,
                                      LOOKUP_BINDER.masterpolicy ,
                                      LOOKUP_BINDER.yoa ,
                                      LOOKUP_BINDER.bordereaufrequency ,
                                      LOOKUP_BINDER.masterepi ,
                                      LOOKUP_BINDER.Source ,
                                      LOOKUP_BINDER.EPI_CCY ,
                                      MIN(mstr_plcy_2) OVER ( PARTITION BY PLCY_NBR ) min_MSTR_PLCY_2 ,
                                      PLCY_NBR ,
                                      MSTR_PLCY ,
                                      MSTR_PLCY_CD ,
                                      MSTR_PLCY_1 ,
                                      MSTR_PLCY_CD_1 ,
                                      MSTR_PLCY_2 ,
                                      MSTR_PLCY_CD_2 ,
                                      MSTR_PLCY_3 ,
                                      MSTR_PLCY_CD_3
                               FROM   EDW_PREPROD.dbo.LOOKUP_BINDER LOOKUP_BINDER
                               LEFT OUTER JOIN dbo.MAP_POLICY_DIRECT AS mpd
                                      ON policynumber = mpd.PLCY_NBR
                                         AND MPD.MSTR_PLCY_1 <> '$NOOID'
                                         AND MPD.MSTR_PLCY_2 <> '$NOOID'
                                         AND MSTR_PLCY_3 = '$NOOID'
                              WHERE LOOKUP_BINDER.policytype LIKE 'Master%'
                              AND mpd.policy_source IN ('OPENBOX', 'GENIUS')

                               UNION ALL
                               SELECT LOOKUP_BINDER.policynumber ,
                                      LOOKUP_BINDER.policytype ,
                                      LOOKUP_BINDER.masterpolicy ,
                                      LOOKUP_BINDER.yoa ,
                                      LOOKUP_BINDER.bordereaufrequency ,
                                      LOOKUP_BINDER.masterepi ,
                                      LOOKUP_BINDER.Source ,
                                      LOOKUP_BINDER.EPI_CCY ,
                                      MIN(mstr_plcy_2) OVER ( PARTITION BY PLCY_NBR ) min_MSTR_PLCY_2 ,
                                      PLCY_NBR ,
                                      MSTR_PLCY ,
                                      MSTR_PLCY_CD ,
                                      MSTR_PLCY_1 ,
                                      MSTR_PLCY_CD_1 ,
                                      MSTR_PLCY_2 ,
                                      MSTR_PLCY_CD_2 ,
                                      MSTR_PLCY_3 ,
                                      MSTR_PLCY_CD_3
                               FROM   EDW_PREPROD.dbo.LOOKUP_BINDER LOOKUP_BINDER
                               LEFT OUTER JOIN dbo.MAP_POLICY_DIRECT AS mpd
                                      ON masterpolicy = mpd.PLCY_NBR									  
                                         AND MPD.MSTR_PLCY_1 <> '$NOOID'
                                         AND MPD.MSTR_PLCY_2 <> '$NOOID'
                                         AND MSTR_PLCY_3 = '$NOOID' 
			      WHERE LOOKUP_BINDER.policytype LIKE 'Declaration%'
                              AND mpd.policy_source IN ('OPENBOX', 'GENIUS')
                                                     UNION
                                --edw 2 sources don't have the MSTR_PLCY_1 fields populated

                                SELECT LOOKUP_BINDER.policynumber ,
                                      LOOKUP_BINDER.policytype ,
                                      LOOKUP_BINDER.masterpolicy ,
                                      LOOKUP_BINDER.yoa ,
                                      LOOKUP_BINDER.bordereaufrequency ,
                                      LOOKUP_BINDER.masterepi ,
                                      LOOKUP_BINDER.Source ,
 		      LOOKUP_BINDER.EPI_CCY ,
     		      --MAX(MSTR_PLCY_CD_2) OVER ( PARTITION BY PLCY_NBR ) min_MSTR_PLCY_2 ,  -- what is the purpose of this? min id of what? section?                              			
                                      BE_ID min_MSTR_PLCY_2 , 
                                      PLCY_NBR ,
                                      MSTR_PLCY ,
                                      MSTR_PLCY_CD ,
                                      MSTR_PLCY_1 ,
                                      MSTR_PLCY_CD_1 ,
                                      MSTR_PLCY_2 ,
                                      MSTR_PLCY_CD_2 ,
                                      MSTR_PLCY_3 ,
                                      MSTR_PLCY_CD_3
                               FROM   EDW_PREPROD.dbo.LOOKUP_BINDER LOOKUP_BINDER
                               LEFT OUTER JOIN dbo.MAP_POLICY_DIRECT AS mpd                               
                                      ON policynumber = mpd.PLCY_NBR
                                      AND mpd.policy_source = LOOKUP_BINDER.Source
                                         AND ISNULL(MPD.MSTR_PLCY_CD_1, '$NOOID') <> '$NOOID'
                                         AND ISNULL(MPD.MSTR_PLCY_CD_2, '$NOOID') <> '$NOOID'
                                         AND ISNULL(MPD.MSTR_PLCY_CD_3, '$NOOID') <> '$NOOID'
                                where 1=1 
                                AND LOOKUP_BINDER.Source IN ('WEBSURE')
                                --AND LOOKUP_BINDER.policynumber = 'AWCD00211/231623'
                                AND mpd.MSTR_PLCY_CD_1 = '1'

                                         )

                    SELECT DISTINCT CASE WHEN LOOKUP_BINDER.Source != 'WEBSURE' THEN coalesce(PLCY_NBR,'Uncoded') ELSE
                     CASE WHEN policytype LIKE 'MASTER%' THEN policynumber ELSE masterpolicy END END AS calculatedmasterpolicy ,
                            policynumber ,
                            policytype ,
                            masterpolicy,
                            yoa ,
                            bordereaufrequency ,
                            masterepi ,
                            Source ,
                            EPI_CCY ,
                            min_MSTR_PLCY_2 AS DIRECT_MSTR_PLCY_OID
                    FROM    LOOKUP_BINDER
                    WHERE 1 = 1
                    --AND coalesce(min_MSTR_PLCY_2,'-9999') = coalesce(MSTR_PLCY_2,'-9999')
                    AND CASE WHEN LOOKUP_BINDER.Source != 'WEBSURE' THEN coalesce(min_MSTR_PLCY_2,'-9999') ELSE '1' END = CASE WHEN LOOKUP_BINDER.Source != 'WEBSURE' THEN coalesce(MSTR_PLCY_2,'-9999') ELSE '1' END
       
            
            


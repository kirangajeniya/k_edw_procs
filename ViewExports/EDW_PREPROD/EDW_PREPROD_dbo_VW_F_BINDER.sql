
CREATE VIEW [dbo].[VW_F_BINDER]
AS

                                                     WITH LOOKUP_BINDER AS ( SELECT LOOKUP_BINDER.policynumber ,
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
                                      MSTR_PLCY_CD_3,mpd.branch_cd
                               FROM   EDW_PREPROD.dbo.LOOKUP_BINDER LOOKUP_BINDER
                               LEFT OUTER JOIN dbo.MAP_POLICY_DIRECT AS mpd
                                      ON policynumber = mpd.PLCY_NBR
                                         AND MPD.MSTR_PLCY_1 <> '$NOOID'
                                         AND MPD.MSTR_PLCY_2 <> '$NOOID'
		         and MSTR_PLCY_3 = '$NOOID' 
                                where 1=1 
                                AND mpd.policy_source IN ('OPENBOX', 'GENIUS')
                                --AND LOOKUP_BINDER.policynumber = 'P026157/002'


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
                                      MSTR_PLCY_CD_3,mpd.branch_cd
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

								/*masterepi <> 0.0 zero amounts are OK  */
								)
                    SELECT  DISTINCT policynumber ,branch_cd,
                            policytype ,
                            masterpolicy ,
                            yoa ,
                            bordereaufrequency ,
                            masterepi ,
                            Source ,
	            EPI_CCY ,
                            min_MSTR_PLCY_2  as DIRECT_MSTR_PLCY_OID,
'-9999' as solvency_II_regulatory_key
                    FROM    LOOKUP_BINDER
                    WHERE 1 = 1
                    --AND min_MSTR_PLCY_2 = MSTR_PLCY_2
                    AND CASE WHEN LOOKUP_BINDER.Source != 'WEBSURE' THEN min_MSTR_PLCY_2 ELSE '1' END = CASE WHEN LOOKUP_BINDER.Source != 'WEBSURE' THEN MSTR_PLCY_2 ELSE '1' END
            
            
            

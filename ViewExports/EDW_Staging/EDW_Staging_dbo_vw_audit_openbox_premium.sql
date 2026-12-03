

CREATE VIEW [dbo].[vw_audit_openbox_premium]
AS


    WITH    policy_list
          AS ( SELECT    DISTINCT
                        p.sPolicyReference COLLATE DATABASE_DEFAULT AS PLCY_NBR
               FROM     SRC_LLOYDS_DB.dbo.PolicySection ps
                        JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                        JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                            AND ip.end_day_key IS NULL
                                                            AND ip.source_key = 1
                        JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
               WHERE    EIS.lEntityKey = 614
                        AND bt.business_type_name = 'direct'
                        AND ESM.sEntityStateMember NOT IN (
                        'Submission Data Entry',
                                                              --'Written',
                        'Declined', 'Quoted', 'NTU' )
               UNION
               SELECT    DISTINCT
                        mpd.PLCY_NBR COLLATE DATABASE_DEFAULT
               FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                        JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
               WHERE    mpd.BE_ID LIKE 'L%'
                        AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.
             )
    SELECT  plist.PLCY_NBR,
			a.status_name AS SRC_STATUS,
			b.status_name AS EDW_STATUS,
			SUM(ISNULL(SRC_LLOYDS_DB_PREMIUM, 0)) AS SRC_Lloyds_DB_Openbox_Premium,
            SUM(ISNULL(EDW_PREMIUM, 0)) AS EDW_Openbox_Premium ,
			SUM(ISNULL(SRC_LLOYDS_DB_PREMIUM, 0)) - SUM(ISNULL(EDW_PREMIUM, 0)) AS DIFF
    FROM    policy_list plist
            LEFT JOIN ( SELECT  PLCY_NBR ,
                                SRC_LLOYDS_DB_PREMIUM ,
                                status_name
                        FROM    ( SELECT    p.sPolicyReference AS PLCY_NBR ,
                                            ESM.sEntityStateMember AS status_name ,
                                            SRC_LLOYDS_DB_PREMIUM = SUM(CASE
                                                              WHEN ESM.sEntityStateMember IN (
                                                              'Submission Data Entry',
                                                              --'Written',
                                                              'Declined',
                                                              'Quoted', 'Void', 'NTU' )
                                                              THEN 0
                                                              ELSE CAST(( ( ISNULL(ps.dActualSignedLinePC,
                                                              ps.dActualEstimatedLinePC)
                                                              / 100 )
                                                              * ( pl.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                              END) 
                                  FROM      SRC_LLOYDS_DB.dbo.PolicySection ps
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                                            JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                              AND ip.end_day_key IS NULL
                                                              AND ip.source_key = 1
                                            JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
                                  WHERE     EIS.lEntityKey = 614
                                            AND bt.business_type_name = 'direct'
                                            AND ESM.sEntityStateMember NOT IN (
                                            'Submission Data Entry',
                                                              --'Written',
                                            'Declined', 'Quoted', 'Void' )
                                  GROUP BY  p.sPolicyReference ,
                                            ESM.sEntityStateMember
                                ) l
                        WHERE   SRC_LLOYDS_DB_PREMIUM != 0
   --ORDER BY l.PLCY_NBR
                      ) AS a ON a.PLCY_NBR = plist.PLCY_NBR
            LEFT JOIN (
  
--edw_preprod direct premium
                        SELECT  PLCY_NBR ,
                                EDW_PREMIUM ,
                                EDW_COMMISION ,
                                status_name
                        FROM    ( SELECT    mpd.PLCY_NBR ,
                                            SUM(rs.PREMIUM) AS EDW_PREMIUM ,
                                            SUM(rs.COMMISION) AS EDW_COMMISION ,
                                            pst.BE_NAME AS status_name
                                  FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                                            JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                                            LEFT JOIN EDW_PREPROD..ATT_PLCY_STAT pst ON pst.PLCY_STAT_CD = mpd.PLCY_STAT_CD
                                  WHERE     mpd.BE_ID LIKE 'L%'
                                            AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.
                                  GROUP BY  mpd.PLCY_NBR ,
                                            pst.BE_NAME
                                ) l
                        WHERE   EDW_PREMIUM != 0
                      ) AS b ON b.PLCY_NBR = plist.PLCY_NBR COLLATE DATABASE_DEFAULT
			GROUP BY plist.PLCY_NBR,
				a.status_name,
			b.status_name
			HAVING ABS(SUM(ISNULL(SRC_LLOYDS_DB_PREMIUM, 0)) - SUM(ISNULL(EDW_PREMIUM, 0))) > 1




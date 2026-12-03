
CREATE VIEW [openbox_insight].[stage_policy_llysing]
AS

SELECT  pol.sPolicyReference , --Declarations for P09720L
                                                br.branch_mapping_key
                                        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX a
                                                INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol ON a.PolicyNumber = pol.sPolicyReference COLLATE Latin1_General_CI_AI
                                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyFolder pf ON pf.lPolicyFolderKey = pol.lPolicyFolderKey
                                                INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmpol ON tmpol.lTypeOfMasterPolicyKey = pf.lTypeOfMasterPolicyKey
                                                INNER JOIN ( SELECT
                                                              p.lPolicyKey ,
                                                              p.sPolicyReference
                                                             FROM
                                                              SRC_LLOYDS_DB.dbo.Policy p
                                                             WHERE
                                                              SUBSTRING(p.sPolicyReference,
                                                              1, 7) = 'P09720L'
                                                              AND CAST(SUBSTRING(p.sPolicyReference,
                                                              8, 2) AS INTEGER) >= 16
                                                           ) masterpol ON pol.lMasterPolicyKey = masterpol.lPolicyKey
                                                CROSS JOIN Insight.mapping.branches br
                                        WHERE   pf.lTypeOfMasterPolicyKey <> 1 -- not open market
                                                AND br.branch_code = 'LLYSING'
                                        UNION
                                        SELECT  p.sPolicyReference , -- Masters for P09720L
                                                br.branch_mapping_key
                                        FROM    SRC_LLOYDS_DB.dbo.Policy p
                                                CROSS JOIN Insight.mapping.branches br
                                        WHERE   SUBSTRING(p.sPolicyReference,
                                                          1, 7) = 'P09720L'
                                                AND CAST(SUBSTRING(p.sPolicyReference,
                                                              8, 2) AS INTEGER) >= 16
                                                AND br.branch_code = 'LLYSING'

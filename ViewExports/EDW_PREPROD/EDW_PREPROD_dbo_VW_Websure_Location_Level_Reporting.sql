
 /*****************************************************************************
	**		Name:	websure.tblExtraInfo
	**		Desc:	
	**
	**		Date:		    Author:			       Description:
	**		----------	-----------------  ---------------------------------------
  **	  02/22/2022	  Sekhar Mandava    Initial version.
  **                                   Websure location repor Websure data into EDW. SD-173249
        **              2024-02-01      Brent Dej          SD-270955 Include new Scheme 692 (GM Commericial UKC)
        **
        **
	******************************************************************************/
--SELECT * FROM aw_stg.websure.tblExtraInfo

CREATE     VIEW [dbo].[VW_Websure_Location_Level_Reporting]
AS(
SELECT DISTINCT
       ISNULL(NULLIF(LTRIM(RTRIM(SUBSTRING(pol.CertificateNumber, 1, 15))), ''), '-9999') + '/'
       + CAST(pol.PolicyCode AS VARCHAR(10)) AS [PolicyCode],
       pol.[PolicyHolder] [Insured],
       pol.[CoverFrom] [Inception Date],
       pol.[CoverTo] [Expiry Date],
	   pol.PolicyStatus,
	  ploc.[CoverFrom] [Effective Date],
       ploc.[Address1],
       CASE
           WHEN ISNULL(ploc.[Address3], '') = '' THEN
               ''
           ELSE
               ploc.[Address2]
       END [Address2],
       COALESCE(NULLIF(ploc.[Address4], ''), NULLIF(ploc.[Address3], ''), ploc.[Address2]) [Town],
       ploc.[Postcode] [Full Postcode],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(pdUplift.ExtraInfo2, 'None')
           ELSE
               ISNULL(pdloc.ExtraInfo2, 0)
       END Uplift_Buildings,
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(pdUplift.ExtraInfo3, 'None')
           ELSE
               ISNULL(pdloc.ExtraInfo4, 0)
       END Uplift_Tenents_imprmnts,
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(pdUplift.ExtraInfo11, 'None')
           ELSE
               ISNULL(pdloc.ExtraInfo5, 0)
       END Uplift_contents,
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric1], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric1], 0)
       END AS [Building Sum insured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric2], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric2], 0)
       END AS [Loss of Rent Sum insured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric3], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric3], 0)
       END AS [Tenants improvement Sum insured],



       -- [Stock in the Open Sum Assured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric7], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric7], 0)
       END [Office Computer Equipment Sum insured],
       -- [Office Computer Equipment Sum Assured]
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric6], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric6], 0)
       END [Portable Power Tools Sum insured],
       --[Portable Power Tools Sum Assured]
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric4], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric4], 0)
       END [Contents (other) && Stock SI sum insured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric8], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric8], 0)
       END [Stock in Trade Sum insured(excluding Target Stock)],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric14], 0)
           ELSE
               ISNULL(pdlocM.[extranumeric1], 0)
       END [Misc sum insured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.[ExtraNumeric9], 0)
           ELSE
               ISNULL(pdloc.[ExtraNumeric9], 0) +   ISNULL(pdloct.[ExtraNumeric1], 0)
       END [Stock in the open Sum insured],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               ISNULL(ploc.ExtraNumeric19, 0)
           ELSE
               ISNULL(bi.[SumInsured], 0)
       END [Business Interruption Sum Insured],
       pdlocB.ExtraInfo2 AS Basis,
       pdlocB.ExtraNumeric2 MIP,
       ISNULL(pol.[ExtraNumeric7], 0) [Gravity Risk Share],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               FI.[FloodIncluded]
           ELSE
               bi.[FloodIncluded]
       END AS FloodIncluded,
       ISNULL(lkp2.Name, 'Uncoded') [Occupancy],
       constsec.[ExtraInfo7] [Year Built],
       constsec.[ExtraInfo8] [Number of Floors],
       constsec.[ExtraInfo33] [Wall Construction Codes],
       constsec.[ExtraInfo34] [Roof Construction Codes],
       constsec.[ExtraInfo35] [Floors Construction Codes],
       constsec.[ExtraInfo36] [Linings Construction Codes],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               xs672.[FloodDeductible]
           ELSE
               xs612.[FloodDeductible]
       END [FloodDeductible],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               xs672.[WindstormDeductible]
           ELSE
               xs612.[WindstormDeductible]
       END [WindstormDeductible],
       CASE
           WHEN pol.[SchemeCode] IN (672, 692) THEN
               xs672.[QuakeDeductible]
           ELSE
               xs612.[QuakeDeductible]
       END [QuakeDeductible],
       pol.[ExtraInfo13] [Product],
       pol.SchemeCode,
       polxsLimit.Policy_limit,
       xsLimit.PolicyLocation_limit,
       polxsLimit.Basis AS Limit_basis,
       polExcessLimit.Policy_excess,
       ExcessLimit.PolicyLocation_excess,
       polExcessLimit.Excess_Basis,
       polExcessLimit.XSLimitItem
FROM [AW_STG].[websure].[qryEDW_Policy] pol
    JOIN [AW_STG].[websure].[tblPolicyLocation] ploc
        ON pol.[PolicyCode] = ploc.[PolicyID]
    LEFT JOIN [AW_STG].[websure].[qryEDW_Lookup] lkp2
        ON ploc.ExtraInfo2 = lkp2.Code
           AND lkp2.ListID = 'Trades'
    LEFT JOIN [AW_STG].[websure].[tblExtraInfo] pdloc
        ON ploc.[PolicyID] = pdloc.[RecordID]
           AND ploc.[LocationID] = pdloc.[RecordID2]
           AND pdloc.[TabName] IN ( 'PDLoc' )  -- removed 'PDTarget', 
		    LEFT JOIN [AW_STG].[websure].[tblExtraInfo] pdloct
        ON ploc.[PolicyID] = pdloct.[RecordID]
           AND ploc.[LocationID] = pdloct.[RecordID2]
           AND pdloct.[TabName] IN ( 'PDTarget' )  -- removed 'PDTarget', 
    LEFT JOIN
    (
        SELECT SUM(ISNULL([ExtraNumeric1], 0)) extranumeric1,
               RecordID,
               RecordID2
        FROM [AW_STG].[websure].[tblExtraInfo]
        WHERE [TabName] IN ( 'PDMisc' )
        GROUP BY RecordID,
                 RecordID2
    ) pdlocM
        ON ploc.[PolicyID] = pdlocM.[RecordID]
           AND ploc.[LocationID] = pdlocM.[RecordID2]
    LEFT JOIN [AW_STG].[websure].[tblExtraInfo] pdlocB
        ON ploc.[PolicyID] = pdlocB.[RecordID]
           AND pdlocB.[TabName] IN ( 'BIMain' )
    LEFT JOIN [AW_STG].[websure].[tblExtraInfo] constsec
        ON ploc.[PolicyID] = constsec.[RecordID]
           AND ploc.[LocationID] = constsec.[RecordID2]
           AND constsec.[TabName] IN ( 'ConstSec' )
    LEFT JOIN [AW_STG].[websure].[tblExtraInfo] pdUplift
        ON ploc.[PolicyID] = pdUplift.[RecordID]
           AND pdUplift.[TabName] IN ( 'PD' )
    LEFT JOIN
    (
        SELECT pii.[PolicyCode],
               pii.[LocationCode],
               pii.[PremiumID],
               SUM(pii.[SumInsured]) [SumInsured],
               MAX([FloodIncluded]) [FloodIncluded],
               SUM(subitem.[FloodDeductible]) [FloodDeductible],
               SUM(subitem.[WindstormDeductible]) [WindstormDeductible],
               SUM(subitem.[QuakeDeductible]) [QuakeDeductible]
        FROM [AW_STG].[websure].[qryEDW_PolicyInsuredItem] pii
            LEFT JOIN
            --premiums without subitems not found in websure
            (
                SELECT [InsuredID],
                       SUM(   CASE
                                  WHEN [Description] = 'Flood' THEN
                                      [StdPremium]
                              END
                          ) [FloodDeductible],
                       MAX(   CASE
                                  WHEN [Description] = 'Flood'
                                       AND [Included] = 1 THEN
                                      'Y'
                                  ELSE
                                      'N'
                              END
                          ) [FloodIncluded],
                       SUM(   CASE
                                  WHEN [Description] = 'Windstorm' THEN
                                      [StdPremium]
                              END
                          ) [WindstormDeductible],
                       SUM(   CASE
                                  WHEN [Description] = 'Earthquake & Sub Fire' THEN
                                      [StdPremium]
                              END
                          ) [QuakeDeductible]
                FROM [AW_STG].[websure].[tblSubItem]
                WHERE [Description] IN ( 'Flood', 'Windstorm', 'Earthquake & Sub Fire' )
                GROUP BY [InsuredID]
            ) subitem
                ON pii.[InsuredID] = subitem.[InsuredID]
        WHERE SUBSTRING(pii.[PremiumID], 1, 4) = 'BI  '
              AND pii.[InsuredName] NOT LIKE '%(Theft)'
              AND NOT pii.[SumInsured] IS NULL
              AND NOT pii.[LocationCode] IS NULL
        GROUP BY pii.[PolicyCode],
                 pii.[LocationCode],
                 [PremiumID]
    ) bi
        ON ploc.[PolicyID] = bi.[PolicyCode]
           AND ploc.[LocationID] = bi.[LocationCode]
    LEFT JOIN
    (
        SELECT [ParentKey],
               [PolicyID],
               SUM(   CASE
                          WHEN [Peril] = 'FL' THEN
                              [Amount]
                      END
                  ) [FloodDeductible],
               SUM(   CASE
                          WHEN [Peril] = 'WS' THEN
                              [Amount]
                      END
                  ) [WindstormDeductible],
               SUM(   CASE
                          WHEN [Peril] = 'EQ' THEN
                              [Amount]
                      END
                  ) [QuakeDeductible]
        FROM [AW_STG].[websure].[tblPolicyXSLimit]
        WHERE [TableName] = 'tblPolicyLocation'
              AND [Peril] IN ( 'FL', 'WS', 'EQ' )
        GROUP BY [ParentKey],
                 [PolicyID]
    ) xs612
        ON xs612.[ParentKey] = ploc.[LocationID]
           AND ploc.[PolicyID] = xs612.[PolicyID]
    LEFT JOIN
    (
        SELECT [ParentKey],
               [PolicyID],
               SUM(   CASE
                          WHEN [Peril] = 'FL' THEN
                              [Amount]
                      END
                  ) [FloodDeductible],
               SUM(   CASE
                          WHEN [Peril] = 'WS' THEN
                              [Amount]
                      END
                  ) [WindstormDeductible],
               SUM(   CASE
                          WHEN [Peril] = 'EQ' THEN
                              [Amount]
                      END
                  ) [QuakeDeductible]
        FROM [AW_STG].[websure].[tblPolicyXSLimit]
        WHERE [TableName] = 'tblSection'
              AND [Peril] IN ( 'FL', 'WS', 'EQ' )
        GROUP BY [ParentKey],
                 [PolicyID]
    ) xs672
        ON ploc.[PolicyID] = xs672.[PolicyID]
    JOIN --restrict to only policies with BD or BI
    (
        SELECT pii.[PolicyCode]
        FROM [AW_STG].[websure].[qryEDW_PolicyInsuredItem] pii
        WHERE SUBSTRING(pii.[PremiumID], 1, 4) IN ( 'PD  ', 'BI  ', 'TR  ' )
              AND NOT ISNULL(pii.[SumInsured], 0) = 0
        GROUP BY pii.[PolicyCode]
    ) pdbi
        ON ploc.[PolicyID] = pdbi.[PolicyCode]
    LEFT JOIN
    (
        SELECT PolicyID,
               MAX(   CASE
                          WHEN [Description] = 'Flood'
                               AND [Included] = 1 THEN
                              'Y'
                          ELSE
                              'N'
                      END
                  ) [FloodIncluded]
        FROM [AW_STG].[websure].[tblSubItem]
        WHERE [Description] IN ( 'Flood', 'Windstorm', 'Earthquake & Sub Fire' )
        GROUP BY PolicyID
    ) FI
        ON ploc.[PolicyID] = FI.PolicyID
		  LEFT OUTER JOIN
    (
        SELECT [ParentKey],
               [PolicyID],
               
                       ISNULL(Amount, 0) Policy_limit,
            
               
               Basis
        FROM [AW_STG].[websure].[tblPolicyXSLimit]
        WHERE [TableName] IN ( 'tblPolicy' )
              AND Category = 'Policy Limit'
    ) polxsLimit
        ON polxsLimit.PolicyID = ploc.PolicyID
           AND polxsLimit.ParentKey =  ploc.PolicyID
                                      
    LEFT OUTER JOIN
    (
        SELECT [ParentKey],
               [PolicyID],
               
             
                       ISNULL(Amount, 0) AS PolicyLocation_limit,
           
               Basis
        FROM [AW_STG].[websure].[tblPolicyXSLimit]
        WHERE [TableName] IN ( 'tblPolicyLocation' )
              AND Category = 'Policy Limit'
    ) xsLimit
        ON xsLimit.PolicyID = ploc.PolicyID
           AND xsLimit.ParentKey = CASE
                                       WHEN xsLimit.ParentKey = xsLimit.PolicyID THEN
                                           ploc.PolicyID
                                       ELSE
                                           ploc.[LocationID]
                                   END
    LEFT OUTER JOIN
    (
        SELECT [ParentKey],
               [PolicyID],
               
               
                       ISNULL(Amount, 0)
               [PolicyLocation_excess]
               
        FROM [AW_STG].[websure].[tblPolicyXSLimit]
        WHERE [TableName] IN ( 'tblPolicyLocation' )
              AND XSLimitType = 'XS'
              AND Peril ='zz' 
			  
    ) ExcessLimit
        ON ExcessLimit.PolicyID = ploc.PolicyID
           AND ExcessLimit.ParentKey = CASE
                                           WHEN ExcessLimit.ParentKey = ExcessLimit.PolicyID THEN
                                               ploc.PolicyID
                                           ELSE
                                               ploc.[LocationID]
                                       END
LEFT OUTER JOIN (SELECT [ParentKey],
       [PolicyID],
        
               ISNULL(Amount, 0)
        [Policy_excess],Basis AS Excess_Basis,
               XSLimitItem
FROM [AW_STG].[websure].[tblPolicyXSLimit]
WHERE [TableName] IN ( 'tblPolicy' )
      AND XSLimitType = 'XS'
      AND Peril = 'zz') polExcessLimit
        ON polExcessLimit.PolicyID = ploc.PolicyID
           
 
WHERE 1 = 1
      AND pol.SchemeCode IN ( 612, 672, 692 )
      AND pol.PolicyStatus IN( 'Lapsed', 'OnRisk', 'Renewed', 'Cancelled')
      AND pol.CoverFrom >= '2017-12-16'
 
);



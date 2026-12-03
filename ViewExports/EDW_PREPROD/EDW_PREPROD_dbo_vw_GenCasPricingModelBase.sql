
-- drop VIEW [dbo].[vw_GenCasPricingModelBase]
CREATE VIEW [dbo].[vw_GenCasPricingModelBase]
AS
SELECT 
	Branch, 
    [Assured Name], 
    Pol.[Policy Number], 
    [Industry Class], 
    [Hazard Group], 
    [Pollution Code], 
    [Coverage Trigger],
    [Broker Name],
    [U/W], 
    [Inception Date], 
    [Expiry Date], 
    [Alt Exposure Base Units], 
    [Alt Exp US], 
    [Alt Exp Row], 
    CAST(CASE WHEN Rev.Revenue_US IS NOT NULL THEN Revenue_US ELSE Pol.[U.S. Revenue] END as NUMERIC(18,5)) as [U.S. Revenue], 
    CAST(CASE WHEN Rev.Revenue_ROW IS NOT NULL THEN Revenue_ROW ELSE Pol.[R.O.W. Revenue] END as NUMERIC(18,5)) as [R.O.W. Revenue], 
    CAST(CASE WHEN Rev.Revenue_US IS NOT NULL THEN Revenue_US ELSE Pol.[U.S. Revenue] END as NUMERIC(18,5)) + CAST(CASE WHEN Rev.Revenue_ROW IS NOT NULL THEN Revenue_ROW ELSE Pol.[R.O.W. Revenue] END as NUMERIC(18,5)) as [Total Revenue], 
    [AWAC Limit], 
    [Part Of],
    Attachment, 
	Premium, 
    [Brokerage Commission %], 
    [R.O.E.], 
    [Original Currency Code], 
    [Policy Status]
FROM
(
SELECT    
				--CASE 
				--	WHEN 
				--		c0.BRANCH_CD = 'BERMUDA' THEN 'Bermuda' 
				--	WHEN 
				--		c0.BRANCH_CD = 'DUBLIN' THEN 'Dublin' 
				--	WHEN 
				--		c0.BRANCH_CD = 'LONDON' THEN 'London' 
    --                WHEN 
				--		c0.BRANCH_CD = 'HNGKNG' then 'Hong Kong'
    --                ELSE 
				--		c0.BRANCH_CD END AS Branch, 
						ltrim(rtrim(replace(REPLACE(c0.BRANCH_NAME,'AWAC ',''),' Branch',''))) as Branch,
                       c0.ASSRD_LEGAL_NM AS [Assured Name], 
                       c0.PLCY_NBR AS [Policy Number], 
                      coguda01.INDUSTRY_CLASS AS [Industry Class], 
                      coguda01.PLCY_SD_FLG_5 AS [Hazard Group], 
                      coguda01.POLLUTION_CODE AS [Pollution Code], 
                      c0.PLCY_COV_TYPE_NAME AS [Coverage Trigger], 
                      c0.BRKR_NAME AS [Broker Name], c0.UW_NAME AS [U/W], 
                      c0.INCEPT__1 AS [Inception Date], 
                      c0.EXP__1 AS [Expiry Date], 
                      CASE WHEN ALT_EXPOSURE_BASE_UNITS IN ('.00000000','Uncoded','Not classified at this level') THEN '' ELSE ALT_EXPOSURE_BASE_UNITS END AS [Alt Exposure Base Units], 
                      CAST(CASE WHEN ALT_EXP_US IN ('.00000000','Uncoded','Not classified at this level') THEN 0 ELSE CONVERT(float(53), ALT_EXP_US) END AS NUMERIC(18, 5)) AS [Alt Exp US], 
                      CAST(CASE WHEN ALT_EXP_ROW IN ('.00000000','Uncoded','Not classified at this level') THEN 0 ELSE CONVERT(float(53), ALT_EXP_ROW) END AS NUMERIC(18, 5)) AS [Alt Exp Row], 
                      CAST(CASE WHEN c0.ASSURED_TOTAL_REVENUE IN ('.00000000','Uncoded','Not classified at this level') THEN 0.00 ELSE CONVERT(float(53), c0.ASSURED_TOTAL_REVENUE) END AS NUMERIC(18, 5)) AS [U.S. Revenue], 
                      CAST(CASE WHEN (c0.ASSRD_ANN_REV IN ('.00000000','Uncoded','Not classified at this level')) THEN 0.00 ELSE CONVERT(float(53), c0.ASSRD_ANN_REV) END - CASE WHEN (c0.ASSURED_TOTAL_REVENUE IN ('.00000000','Uncoded','Not classified at this level')) THEN 0.00 ELSE CONVERT(float(53), c0.ASSURED_TOTAL_REVENUE) END AS NUMERIC(18, 5)) AS [R.O.W. Revenue], 
                      CAST(CASE WHEN c0.ASSRD_ANN_REV IN ('.00000000','Uncoded','Not classified at this level') THEN 0.00 ELSE CONVERT(float(53),c0.ASSRD_ANN_REV) END AS NUMERIC(18, 5)) AS [Total Revenue], 
                      CAST(coguda01.OCC_LIMIT AS NUMERIC(18, 2)) AS [AWAC Limit], 
                      CAST(coguda01.OCC_PART_OF AS NUMERIC(18, 2)) AS [Part Of], CAST(coguda01.OCC_ATTACH AS NUMERIC(18, 5)) AS Attachment, 
                      CAST(SUM(RS_Direct_Underwriting.PREMIUM) AS NUMERIC(18, 5)) AS Premium, CAST(CONVERT(float(53), c0.COMM_P_1) AS NUMERIC(18, 10)) 
                      AS [Brokerage Commission %], CAST(CASE WHEN CAST(SUM(RS_Direct_Underwriting.PREMIUM) AS DOUBLE PRECISION) 
                      / NULLIF (SUM(RS_Direct_Underwriting.PREMIUMUSD), 0) IS NULL THEN 0.00 ELSE CAST(SUM(RS_Direct_Underwriting.PREMIUM) 
                      AS DOUBLE PRECISION) / NULLIF (SUM(RS_Direct_Underwriting.PREMIUMUSD), 0) END AS NUMERIC(18, 5)) AS [R.O.E.], 
                      MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD AS [Original Currency Code], c0.PLCY_STAT_NAME AS [Policy Status]
FROM         dbo.MAP_POLICY_DIRECT AS c0 INNER JOIN
                      dbo.ATT_PLCY_SECT_DET AS coguda01 ON c0.PLCY_SECT_DET = coguda01.BE_ID INNER JOIN
                      dbo.ATT_COV AS coguda02 ON c0.COV = coguda02.BE_ID INNER JOIN
                      WHSUSR.RS_DIRECT_UNDERWRITING AS RS_Direct_Underwriting ON c0.BE_ID = RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID INNER JOIN
                      dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY ON 
                      RS_Direct_Underwriting.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID INNER JOIN
                      dbo.MAP_TRANSACTION_TYPE AS MAP_TRANSACTION_TYPE ON 
                      RS_Direct_Underwriting.TXN_TYPE_OID = MAP_TRANSACTION_TYPE.BE_ID INNER JOIN
                      dbo.MAP_TIME AS T4 ON RS_Direct_Underwriting.TRANSACTION_DATE_DAY__OID = T4.BE_ID
                      
WHERE     (coguda01.END_DATE = '12/31/9999') AND (coguda02.END_DATE = '12/31/9999') AND (MAP_ORIGINAL_CURRENCY.END_DATE = '12/31/9999') AND 
                      (T4.DAY_ <> '$NOOID') AND (MAP_TRANSACTION_TYPE.END_DATE = '12/31/9999') 
                      --AND (c0.BRANCH_NAME IN ('AWAC Bermuda Branch', 
                      --'AWAC Dublin Branch', 'AWAC London Branch','AWAC Hong Kong')) 
                      AND (c0.PLCY_LOB_NAME = 'Excess Liability - General') AND 
                      (c0.PLCY_STAT_NAME NOT IN ('Quote not taken up', 'Quote pending', 'Submission not taken up', 'Submission Pending', 'Uncoded')) AND 
                      (T4.K2PERIOD_OF_TIME BETWEEN '01-Aug-2006' AND GETDATE()) AND (MAP_TRANSACTION_TYPE.TXN_TYPE_NAME IN ('Premium', 'Renewal'))
GROUP BY 

--CASE WHEN c0.BRANCH_CD = 'BERMUDA' THEN 'Bermuda' WHEN c0.BRANCH_CD = 'DUBLIN' THEN 'Dublin' WHEN c0.BRANCH_CD = 'LONDON' THEN
  --                     'London' 
    --                   when c0.BRANCH_CD = 'HNGKNG' then 'Hong Kong'
      --                 ELSE c0.BRANCH_CD END, 
      
      ltrim(rtrim(replace(REPLACE(c0.BRANCH_NAME,'AWAC ',''),' Branch',''))),
      c0.ASSRD_LEGAL_NM, c0.PLCY_NBR, coguda01.INDUSTRY_CLASS, coguda01.PLCY_SD_FLG_5, 
                      coguda01.POLLUTION_CODE, c0.PLCY_COV_TYPE_NAME, c0.BRKR_NAME, c0.UW_NAME, c0.INCEPT__1, c0.EXP__1, 
 --
                     CASE WHEN ALT_EXPOSURE_BASE_UNITS IN ('.00000000','Uncoded','Not classified at this level') THEN '' ELSE ALT_EXPOSURE_BASE_UNITS END, 
                      CAST(CASE WHEN ALT_EXP_US IN ('.00000000','Uncoded','Not classified at this level') THEN 0 ELSE CONVERT(float(53), ALT_EXP_US) END AS NUMERIC(18, 5)) , 
                      CAST(CASE WHEN ALT_EXP_ROW IN ('.00000000','Uncoded','Not classified at this level') THEN 0 ELSE CONVERT(float(53), ALT_EXP_ROW) END AS NUMERIC(18, 5)) , 
                      CAST(CASE WHEN c0.ASSURED_TOTAL_REVENUE IN ('.00000000','Uncoded','Not classified at this level') THEN 0.00 ELSE CONVERT(float(53), c0.ASSURED_TOTAL_REVENUE) END AS NUMERIC(18, 5)) , 
                      CAST(CASE WHEN (c0.ASSRD_ANN_REV IN ('.00000000','Uncoded','Not classified at this level')) THEN 0.00 ELSE CONVERT(float(53), c0.ASSRD_ANN_REV) END - CASE WHEN (c0.ASSURED_TOTAL_REVENUE IN ('.00000000','Uncoded','Not classified at this level')) THEN 0.00 ELSE CONVERT(float(53), c0.ASSURED_TOTAL_REVENUE) END AS NUMERIC(18, 5)) , 
                      CAST(CASE WHEN c0.ASSRD_ANN_REV IN ('.00000000','Uncoded','Not classified at this level') THEN 0.00 ELSE CONVERT(float(53),c0.ASSRD_ANN_REV) END AS NUMERIC(18, 5)) , 
   --                   
                     
                      CAST(coguda01.OCC_LIMIT AS NUMERIC(18, 2)), CAST(coguda01.OCC_PART_OF AS NUMERIC(18, 2)), coguda01.OCC_ATTACH, 
                      MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD, CAST(CONVERT(float(53), c0.COMM_P_1) AS NUMERIC(18, 10)), c0.PLCY_STAT_NAME
) Pol LEFT OUTER JOIN
                         (SELECT     PolicyNumber, SUM(Revenue_US) AS Revenue_US, SUM(Revenue_ROW) AS Revenue_ROW
                            FROM          dbo.LOOKUP_POLICY_SPECIFIC_REVENUE 
                            GROUP BY PolicyNumber) AS rev ON pol.[Policy Number] = rev.PolicyNumber
                            





CREATE VIEW dbo.vw_GenCasPricingModelBaseNew AS
SELECT     
CASE WHEN c0.BRANCH_CD = 'BERMUDA' THEN 'Bermuda' WHEN c0.BRANCH_CD = 'DUBLIN' THEN 'Dublin' WHEN c0.BRANCH_CD = 'LONDON' THEN
'London' ELSE c0.BRANCH_CD END AS Branch, c0.ASSRD_LEGAL_NM AS [Assured Name], c0.PLCY_NBR AS [Policy Number], 
coguda01.INDUSTRY_CLASS AS [Industry Class], coguda01.PLCY_SD_FLG_5 AS [Hazard Group], coguda01.POLLUTION_CODE AS [Pollution Code], 
c0.PLCY_COV_TYPE_NAME AS [Coverage Trigger], c0.BRKR_NAME AS [Broker Name], c0.UW_NAME AS [U/W], c0.INCEPT__1 AS [Inception Date], 
c0.EXP__1 AS [Expiry Date], 
CASE WHEN ALT_EXPOSURE_BASE_UNITS = 'Uncoded' THEN '' ELSE ALT_EXPOSURE_BASE_UNITS END AS [Alt Exposure Base Units], 
CAST(CASE WHEN ALT_EXP_US = 'Uncoded' THEN 0 ELSE CONVERT(float(53), ALT_EXP_US) END AS NUMERIC(18, 5)) AS [Alt Exp US], 
CAST(CASE WHEN ALT_EXP_ROW = 'Uncoded' THEN 0 ELSE CONVERT(float(53), ALT_EXP_ROW) END AS NUMERIC(18, 5)) AS [Alt Exp Row], 
CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevUS,0) <>0 THEN ISNULL(ASSRD_REV.TotRevUS,0) ELSE ASSRD.[U.S. Revenue]  END as NUMERIC(18,5)) AS [U.S. Revenue], 
CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevROW,0) <>0 THEN  ISNULL(ASSRD_REV.TotRevROW,0) ELSE ASSRD.[R.O.W. Revenue] END AS NUMERIC(18,5))  as [R.O.W. Revenue], 
CAST(CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevUS,0) <>0 THEN ISNULL(ASSRD_REV.TotRevUS,0) ELSE ASSRD.[U.S. Revenue]  END as NUMERIC(18,5)) + CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevROW,0) <>0 THEN  ISNULL(ASSRD_REV.TotRevROW,0) ELSE ASSRD.[R.O.W. Revenue] END AS NUMERIC(18,5)) as NUMERIC(18,5))  AS [Total Revenue],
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
                      dbo.MAP_TIME AS T4 ON RS_Direct_Underwriting.TRANSACTION_DATE_DAY__OID = T4.BE_ID LEFT OUTER JOIN
(
SELECT 
ltrim(rtrim(maporf)) as PolicyNumber,
isnull(myenu3,0) as TotRevUS,
isnull(MYENU4,0) AS TotRevROW
, coctco AS Coverage
, mamapc AS Productcode                    
  FROM SRC_GENIUS_DB.dbo.zumadf00_master, SRC_GENIUS_DB.dbo.zucodf00_coverage, 
  SRC_GENIUS_DB.dbo.zum0df00, 
  SRC_GENIUS_DB.dbo.zumydf00                
    WHERE mamanu=comanu and mamase=comase                    
      and comanu=m0manu and comase=m0mase and cocvsq=m0cvsq  
      and m0edsg=myedsg                                      
      and mamapc like 'CASG%' and coctco = 'DATA' 
      AND (MYENU3 <> 0 or MYENU4<>0)  
) ASSRD_REV ON C0.PLCY_NBR=ASSRD_REV.PolicyNumber collate database_default LEFT OUTER JOIN
	(select be_id, start_date,end_date,
	CAST(CASE WHEN ASSURED_TOTAL_REVENUE IN ('Not classified at this level', 'Uncoded') THEN 0.00 ELSE ISNULL(CAST(ASSURED_TOTAL_REVENUE as FLOAT),0) END AS NUMERIC(18, 5)) AS [U.S. Revenue],
	CAST(CASE WHEN ASSRD_ANN_REV IN ('Not classified at this level','Uncoded') THEN 0.00 ELSE ISNULL(CAST(ASSRD_ANN_REV as FLOAT),0) END - CASE WHEN ASSURED_TOTAL_REVENUE IN ('Not classified at this level', 'Uncoded') THEN 0.00 ELSE ISNULL(CAST(ASSURED_TOTAL_REVENUE as FLOAT),0) END AS NUMERIC(18, 5)) AS [R.O.W. Revenue], 
	CAST(CASE WHEN ASSRD_ANN_REV IN ('Not classified at this level','Uncoded') THEN 0.00 ELSE ISNULL(CAST(ASSRD_ANN_REV as FLOAT),0) END AS NUMERIC(18, 5)) AS [Total Revenue]
	from EDW_PREPROD.dbo.ATT_ASSRD) ASSRD ON 
c0.ASSRD=ASSRD.BE_ID and c0.INCEPT__1 BETWEEN ASSRD.START_DATE AND ASSRD.END_DATE	
WHERE     (coguda01.END_DATE = '12/31/9999') AND (coguda02.END_DATE = '12/31/9999') AND (MAP_ORIGINAL_CURRENCY.END_DATE = '12/31/9999') AND 
                      (T4.DAY_ <> '$NOOID') AND (MAP_TRANSACTION_TYPE.END_DATE = '12/31/9999') AND (c0.BRANCH_NAME IN ('AWAC Bermuda Branch', 
                      'AWAC Dublin Branch', 'AWAC London Branch')) AND (c0.PLCY_LOB_NAME = 'Excess Liability - General') AND 
                      (c0.PLCY_STAT_NAME NOT IN ('Quote not taken up', 'Quote pending', 'Submission not taken up', 'Submission Pending', 'Uncoded')) AND 
                      (T4.K2PERIOD_OF_TIME BETWEEN '01-Aug-2006' AND GETDATE()) AND (MAP_TRANSACTION_TYPE.TXN_TYPE_NAME IN ('Premium', 'Renewal'))
GROUP BY CASE WHEN c0.BRANCH_CD = 'BERMUDA' THEN 'Bermuda' WHEN c0.BRANCH_CD = 'DUBLIN' THEN 'Dublin' WHEN c0.BRANCH_CD = 'LONDON' THEN
                       'London' ELSE c0.BRANCH_CD END, c0.ASSRD_LEGAL_NM, c0.PLCY_NBR, coguda01.INDUSTRY_CLASS, coguda01.PLCY_SD_FLG_5, 
                      coguda01.POLLUTION_CODE, c0.PLCY_COV_TYPE_NAME, c0.BRKR_NAME, c0.UW_NAME, c0.INCEPT__1, c0.EXP__1, 
                      CASE WHEN ALT_EXPOSURE_BASE_UNITS = 'Uncoded' THEN '' ELSE ALT_EXPOSURE_BASE_UNITS END, 
                      CAST(CASE WHEN ALT_EXP_US = 'Uncoded' THEN 0 ELSE CONVERT(float(53), ALT_EXP_US) END AS NUMERIC(18, 5)), 
                      CAST(CASE WHEN ALT_EXP_ROW = 'Uncoded' THEN 0 ELSE CONVERT(float(53), ALT_EXP_ROW) END AS NUMERIC(18, 5)), 
                      CAST(coguda01.OCC_LIMIT AS NUMERIC(18, 2)), CAST(coguda01.OCC_PART_OF AS NUMERIC(18, 2)), coguda01.OCC_ATTACH, 
                      MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD, 
CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevUS,0) <>0 THEN ISNULL(ASSRD_REV.TotRevUS,0) ELSE ASSRD.[U.S. Revenue]  END as NUMERIC(18,5)), 
CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevROW,0) <>0 THEN  ISNULL(ASSRD_REV.TotRevROW,0) ELSE ASSRD.[R.O.W. Revenue] END AS NUMERIC(18,5)), 
CAST(CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevUS,0) <>0 THEN ISNULL(ASSRD_REV.TotRevUS,0) ELSE ASSRD.[U.S. Revenue]  END as NUMERIC(18,5)) + CAST(CASE WHEN ISNULL(ASSRD_REV.TotRevROW,0) <>0 THEN  ISNULL(ASSRD_REV.TotRevROW,0) ELSE ASSRD.[R.O.W. Revenue] END AS NUMERIC(18,5)) as NUMERIC(18,5)),
CAST(CONVERT(float(53), c0.COMM_P_1) AS NUMERIC(18, 10)), c0.PLCY_STAT_NAME


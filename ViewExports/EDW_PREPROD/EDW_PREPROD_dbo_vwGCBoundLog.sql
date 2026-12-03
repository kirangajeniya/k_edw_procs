
CREATE VIEW [dbo].[vwGCBoundLog] AS
SELECT     Policy.Branch, Policy.Assured_Name AS [Assured Name], Policy.Policy_Number AS [Policy Number], Policy.Layer_Number AS Layer, 
                      Policy.Industry_Class AS [Industry Class], Policy.Hazard_Group AS [Hazard Group], Policy.Pollution_Code AS [Pollution Code], 
                      Policy.Policy_Coverage_Type AS [Coverage Trigger], CASE WHEN [RIAttach].[Ceded_Policy_Number] IS NULL 
                      THEN 'N.A.' ELSE [RIAttach].[Ceded_Policy_Number] END AS Treaty, Policy.New_Renewal_Flag AS Status, 
                      Policy.Country_of_Origin AS [Country of Origin], Policy.Assumed_Direct_Flag AS [Direct?], Policy.Broker_Name AS Broker, 
                      Policy.Underwriter_Name AS [U/W], CONVERT(VARCHAR(15), Policy.Inception_Date, 107) AS [Inception Date], CONVERT(VARCHAR(15), 
                      Policy.Expiry_Date, 107) AS [Expiry Date], CONVERT(VARCHAR(50), Policy.Alt_Exposure_Base_Units, 1) AS [Alt Exposure Base Units], 
                      substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Alt_Exp_US), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Alt_Exp_US), 1)) -3) AS [Alt Exp US], 
						substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Alt_Exp_Row), 1) ,1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Alt_Exp_Row), 1) ) -3) AS [Alt Exp Row], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Revenue_US), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Revenue_US), 1)) -3) AS [US Revenue], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Revenue_ROW), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Revenue_ROW), 1)) -3) AS [R.O.W. Revenue], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Total_Revenue), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Assured_Total_Revenue), 1)) -3) AS [Total Revenue], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Limit__USD_), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Limit__USD_), 1)) -3) AS [AWAC Limit (USD)], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Part_Of__USD_), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Part_Of__USD_), 1)) -3) AS [Part of (USD)], 
					substring(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Attachment__USD_), 1),1,LEN(CONVERT(VARCHAR(50), CONVERT(money, Policy.Occurrence_Attachment__USD_), 1)) -3) AS [Attachment (USD)], 
					Policy.Transaction_Type AS [Transaction Type], 
                      substring(CONVERT(VARCHAR(50), CAST(SUM(Policy.Premium__USD_) AS MONEY), 1),1,LEN(CONVERT(VARCHAR(50), CAST(SUM(Policy.Premium__USD_) AS MONEY), 1)) -3) AS [Premium (USD)], 
					CAST(Policy.Brokerage_Commission__ AS MONEY) AS [Brokerage %], 
					substring(CONVERT(VARCHAR(50), CAST(SUM(Policy.Brokerage__USD_) AS MONEY), 1) ,1,LEN(CONVERT(VARCHAR(50), CAST(SUM(Policy.Brokerage__USD_) AS MONEY), 1) ) -3)AS [Net Premium (USD)], 
                      Policy.BRCH_GRP_NAME AS BranchGroup
FROM         (SELECT     coguda00.BRANCH_NAME AS Branch, coguda00.ASSRD_NAME AS Assured_Name, coguda00.PLCY_NBR AS Policy_Number, 
                                              MAP_TRANSACTION_TYPE.TXN_TYPE_NAME AS Transaction_Type, REPLACE(coguda01.LAYER_NUMBER, '.00000000', '') 
                                              AS Layer_Number, coguda01.INDUSTRY_CLASS AS Industry_Class, coguda01.PLCY_SD_FLG_5 AS Hazard_Group, 
                                              coguda01.POLLUTION_CODE AS Pollution_Code, coguda00.PLCY_COV_TYPE_NAME AS Policy_Coverage_Type, 
                                              CASE WHEN [coguda00].[RENEW_BUS_NAME] = 'Yes' THEN 'Renewal' WHEN [coguda00].[RENEW_BUS_NAME] = 'No' THEN 'New' ELSE [coguda00].[RENEW_BUS_NAME]
                                               END AS New_Renewal_Flag, coguda00.CTRY_OF_ORIG_CD AS Country_of_Origin, 
                                              coguda00.ASSMD_DIRECT_NAME AS Assumed_Direct_Flag, coguda00.BRKR_NAME AS Broker_Name, 
                                              coguda00.UW_NAME AS Underwriter_Name, coguda00.INCEPT__1 AS Inception_Date, coguda00.EXP__1 AS Expiry_Date, 
                                              CASE WHEN [coguda01].[ALT_EXPOSURE_BASE_UNITS] = 'Uncoded' THEN '' ELSE [coguda01].[ALT_EXPOSURE_BASE_UNITS] END AS Alt_Exposure_Base_Units,
                                               CASE WHEN [coguda01].[ALT_EXP_US] = 'Uncoded' THEN 0 ELSE CONVERT(float(53), [coguda01].[ALT_EXP_US]) END AS Alt_Exp_US, 
                                              CASE WHEN [coguda01].[ALT_EXP_ROW] = 'Uncoded' THEN 0 ELSE CONVERT(float(53), [coguda01].[ALT_EXP_ROW]) END AS Alt_Exp_Row,
                                               coguda01.OCC_LIMIT * coguda01.OCC_EXCH_RT AS Occurrence_Limit__USD_, 
                                              coguda01.OCC_PART_OF * coguda01.OCC_EXCH_RT AS Occurrence_Part_Of__USD_, 
                                              coguda01.OCC_ATTACH * coguda01.OCC_EXCH_RT AS Occurrence_Attachment__USD_, SUM(RS_Direct_Underwriting.PREMIUMUSD) 
                                              AS Premium__USD_, SUM(RS_Direct_Underwriting.PREMIUMUSD + RS_Direct_Underwriting.BROKERAGEUSD) AS Brokerage__USD_, 
                                              CONVERT(real, coguda00.COMM_P_1) AS Brokerage_Commission__, 
                                              CASE WHEN [coguda30].[PLCY_NBR] = 'Uncoded' THEN 'N.A.' ELSE [coguda30].[PLCY_NBR] END AS Ceded_Policy_Number, 
                                              coguda30.PLCY_TYPE_CD AS Ceded_Policy_Type_Code, 
                                              CASE WHEN [coguda00].[ASSRD_ANN_REV] = 'Not classified at this level' THEN 0.00 WHEN [coguda00].[ASSRD_ANN_REV] = 'Uncoded' THEN
                                               0.00 ELSE CONVERT(float(53), [coguda00].[ASSRD_ANN_REV]) END AS Assured_Total_Revenue, 
                                              CASE WHEN [coguda00].[ASSURED_TOTAL_REVENUE] = 'Not classified at this level' THEN 0.00 ELSE CONVERT(float(53), 
                                              [coguda00].[ASSURED_TOTAL_REVENUE]) END AS Assured_Revenue_US, 
                                              CASE WHEN ([coguda00].[ASSRD_ANN_REV] = 'Not classified at this level') THEN 0.00 WHEN ([coguda00].[ASSRD_ANN_REV] = 'Uncoded') 
                                              THEN 0.00 ELSE CONVERT(float(53), [coguda00].[ASSRD_ANN_REV]) 
                                              END - CASE WHEN ([coguda00].[ASSURED_TOTAL_REVENUE] = 'Not classified at this level') THEN 0.00 ELSE CONVERT(float(53), 
                                              [coguda00].[ASSURED_TOTAL_REVENUE]) END AS Assured_Revenue_ROW, coguda00.BRCH_GRP_NAME
                       FROM          dbo.MAP_POLICY_DIRECT AS coguda00 INNER JOIN
                                              WHSUSR.RS_DIRECT_UNDERWRITING AS RS_Direct_Underwriting ON 
                                              coguda00.BE_ID = RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID INNER JOIN
                                              dbo.MAP_TRANSACTION_TYPE AS MAP_TRANSACTION_TYPE ON 
                                              RS_Direct_Underwriting.TXN_TYPE_OID = MAP_TRANSACTION_TYPE.BE_ID INNER JOIN
                                              dbo.MAP_POLICY_RI AS coguda30 ON RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID = coguda30.BE_ID INNER JOIN
                                              dbo.ATT_PLCY_SECT_DET AS coguda31 ON coguda30.PLCY_SECT_DET = coguda31.BE_ID INNER JOIN
                                              dbo.ATT_COV AS coguda32 ON coguda30.COV = coguda32.BE_ID INNER JOIN
                                              dbo.ATT_PLCY_SECT_DET AS coguda01 ON coguda00.PLCY_SECT_DET = coguda01.BE_ID INNER JOIN
                                              dbo.ATT_COV AS coguda02 ON coguda00.COV = coguda02.BE_ID
                       WHERE      (coguda00.PLCY_LOB_CD IN ('C1K', 'C1M', 'C1I', 'C1J')) AND (coguda00.PLCY_STAT_NAME IN ('Booked', 'Cancelled', 'Expired', 'Renewed')) 
                                              AND (coguda30.PLCY_TYPE_CD <> 'FAP') AND 
                                              (MAP_TRANSACTION_TYPE.TXN_TYPE_NAME IN ('Additional Premium', 'Adjustment', 'Brokerage Adjustment', 'Cancellation Premium', 
                                              'Premium', 'Returned Premium', 'Uncoded')) AND (coguda00.BRANCH_CD NOT IN ('DUBLINRI', 'LONDONRI', '-9999', 'USCLEAR')) AND 
                                               (coguda32.START_DATE <= GETDATE()) AND (coguda32.END_DATE > GETDATE()) AND 
                                              (coguda31.START_DATE <= GETDATE()) AND (coguda31.END_DATE > GETDATE()) AND 
                                              (MAP_TRANSACTION_TYPE.START_DATE <= GETDATE()) AND (MAP_TRANSACTION_TYPE.END_DATE > GETDATE()) AND 
                                              (coguda02.START_DATE <= GETDATE()) AND (coguda02.END_DATE > GETDATE()) AND (coguda01.START_DATE <= GETDATE()) AND 
                                              (coguda01.END_DATE > GETDATE())
                       GROUP BY coguda00.BRANCH_NAME, coguda00.BRCH_GRP_NAME, coguda00.ASSRD_NAME, coguda00.PLCY_NBR, 
                                              MAP_TRANSACTION_TYPE.TXN_TYPE_NAME, REPLACE(coguda01.LAYER_NUMBER, '.00000000', ''), coguda01.INDUSTRY_CLASS, 
                                              coguda01.PLCY_SD_FLG_5, coguda01.POLLUTION_CODE, coguda00.PLCY_COV_TYPE_NAME, 
                                              CASE WHEN [coguda00].[RENEW_BUS_NAME] = 'Yes' THEN 'Renewal' WHEN [coguda00].[RENEW_BUS_NAME] = 'No' THEN 'New' ELSE [coguda00].[RENEW_BUS_NAME]
                                               END, coguda00.CTRY_OF_ORIG_CD, coguda00.ASSMD_DIRECT_NAME, coguda00.BRKR_NAME, coguda00.UW_NAME, 
                                              coguda00.INCEPT__1, coguda00.EXP__1, 
                                              CASE WHEN [coguda01].[ALT_EXPOSURE_BASE_UNITS] = 'Uncoded' THEN '' ELSE [coguda01].[ALT_EXPOSURE_BASE_UNITS] END, 
                                              CASE WHEN [coguda01].[ALT_EXP_US] = 'Uncoded' THEN 0 ELSE CONVERT(float(53), [coguda01].[ALT_EXP_US]) END, 
                                              CASE WHEN [coguda01].[ALT_EXP_ROW] = 'Uncoded' THEN 0 ELSE CONVERT(float(53), [coguda01].[ALT_EXP_ROW]) END, 
                                              coguda01.OCC_LIMIT * coguda01.OCC_EXCH_RT, coguda01.OCC_PART_OF * coguda01.OCC_EXCH_RT, 
                                              coguda01.OCC_ATTACH * coguda01.OCC_EXCH_RT, CONVERT(real, coguda00.COMM_P_1), 
                                              CASE WHEN [coguda30].[PLCY_NBR] = 'Uncoded' THEN 'N.A.' ELSE [coguda30].[PLCY_NBR] END, coguda30.PLCY_TYPE_CD, 
                                              CASE WHEN [coguda00].[ASSRD_ANN_REV] = 'Not classified at this level' THEN 0.00 WHEN [coguda00].[ASSRD_ANN_REV] = 'Uncoded' THEN
                                               0.00 ELSE CONVERT(float(53), [coguda00].[ASSRD_ANN_REV]) END, 
                                              CASE WHEN [coguda00].[ASSURED_TOTAL_REVENUE] = 'Not classified at this level' THEN 0.00 ELSE CONVERT(float(53), 
                                              [coguda00].[ASSURED_TOTAL_REVENUE]) END, CASE WHEN ([coguda00].[ASSRD_ANN_REV] = 'Not classified at this level') 
                                              THEN 0.00 WHEN ([coguda00].[ASSRD_ANN_REV] = 'Uncoded') THEN 0.00 ELSE CONVERT(float(53), [coguda00].[ASSRD_ANN_REV]) 
                                              END - CASE WHEN ([coguda00].[ASSURED_TOTAL_REVENUE] = 'Not classified at this level') THEN 0.00 ELSE CONVERT(float(53), 
                                              [coguda00].[ASSURED_TOTAL_REVENUE]) END) AS Policy LEFT OUTER JOIN
                          (SELECT DISTINCT coguda00.PLCY_NBR AS Policy_Number, coguda10.PLCY_NBR AS Ceded_Policy_Number
                            FROM          dbo.MAP_POLICY_DIRECT AS coguda00 INNER JOIN
                                                   WHSUSR.RS_DIRECT_RIATTACHMENTS AS RS_RIAttachments ON 
                                                   coguda00.BE_ID = RS_RIAttachments.DIRECT_MSTR_PLCY_OID INNER JOIN
                                                   dbo.MAP_POLICY_RI AS coguda10 ON RS_RIAttachments.CEDED_MSTR_PLCY_OID = coguda10.BE_ID INNER JOIN
                                                   dbo.ATT_PLCY_SECT_DET AS coguda11 ON coguda10.PLCY_SECT_DET = coguda11.BE_ID INNER JOIN
                                                   dbo.ATT_COV AS coguda12 ON coguda10.COV = coguda12.BE_ID INNER JOIN
                                                   dbo.ATT_PLCY_SECT_DET AS coguda01 ON coguda00.PLCY_SECT_DET = coguda01.BE_ID INNER JOIN
                                                   dbo.ATT_COV AS coguda02 ON coguda00.COV = coguda02.BE_ID
                            WHERE      (coguda00.PLCY_LOB_CD IN ('C1K', 'C1M', 'C1I', 'C1J')) AND (coguda00.PLCY_STAT_NAME IN ('Booked', 'Cancelled', 'Expired', 
                                                   'Renewed')) AND (RS_RIAttachments.InactiveFlag = 'N') AND (coguda12.START_DATE <= GETDATE()) AND 
                                                   (coguda12.END_DATE > GETDATE()) AND (coguda11.START_DATE <= GETDATE()) AND (coguda11.END_DATE > GETDATE()) AND 
                                                   (coguda02.START_DATE <= GETDATE()) AND (coguda02.END_DATE > GETDATE()) AND (coguda01.START_DATE <= GETDATE()) AND 
                                                   (coguda01.END_DATE > GETDATE())) AS RIAttach ON Policy.Policy_Number = RIAttach.Policy_Number
WHERE     (Policy.Brokerage__USD_ <> 0)
GROUP BY Policy.Branch, Policy.BRCH_GRP_NAME, Policy.Assured_Name, Policy.Policy_Number, Policy.Transaction_Type, Policy.Layer_Number, 
                      Policy.Industry_Class, Policy.Hazard_Group, Policy.Pollution_Code, Policy.Policy_Coverage_Type, Policy.New_Renewal_Flag, 
                      Policy.Country_of_Origin, Policy.Assumed_Direct_Flag, Policy.Broker_Name, Policy.Underwriter_Name, Policy.Inception_Date, Policy.Expiry_Date, 
                      Policy.Alt_Exposure_Base_Units, Policy.Alt_Exp_US, Policy.Alt_Exp_Row, Policy.Occurrence_Limit__USD_, Policy.Occurrence_Part_Of__USD_, 
                      Policy.Occurrence_Attachment__USD_, Policy.Brokerage_Commission__, Policy.Assured_Total_Revenue, Policy.Assured_Revenue_US, 
                      Policy.Assured_Revenue_ROW, CASE WHEN [RIAttach].[Ceded_Policy_Number] IS NULL THEN 'N.A.' ELSE [RIAttach].[Ceded_Policy_Number] END


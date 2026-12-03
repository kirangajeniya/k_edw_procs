-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DIS_SG_008


--SELECT * FROM EDW_PREPROD.dbo.LOOKUP_DIS_SG_008

--EXEC [EDW_PREPROD].[dbo].[usp_load_LOOKUP_DIS_SG_008]

CREATE PROCEDURE [dbo].[usp_load_LOOKUP_DIS_SG_008]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_DIS_SG_008
	**		Desc:	Loads dbo.LOOKUP_DIS_SG_008 as part of the Genius real time load.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **		03/02/2016	Robert Mc Gonigle  Initial version.
	**                                   AccuRev 1981. INC0269004, CCB #6417.
	**		03/04/2016	Robert Mc Gonigle  Changed SFSFMT filter.
	**		03/24/2016	Tom Quinn          Added Authorisation Date, Name and Endorsement Number
	**		04/20/2016	Tom Quinn          Added Group By StatsHeaderSequence E3E0CD to TRX subquery to break out amounts
	**		05/05/2016	Tom Quinn		   Added [ExecutiveResponsible]
  **		31/05/2016	Robert Mc Gonigle  Updated to use src_genius_db.rt exclusively rather than
  **                                   src_genius_db.dbo.
	**                                   AccuRev 2345. INC0288920, CCB #6976.
  **		10/08/2016	Robert Mc Gonigle  Updated to use VW_MDM_EXECUTIVE_IN_CHARGE rather than
  **                                   MAP_AAO_EXECUTIVE_RESPONSIBLE.
	**                                   AccuRev 2668, INC0304284, CCB #7309.
  **		27/10/2016	Robert Mc Gonigle  Add a 'current' currency JOIN, so in cases where the
  **                                   transaction is in the future and we have no exchange
  **                                   rate, we can use the current rate.
	**                                   AccuRev 2938, INC0320341, CCB #7693.
  **		24/01/2017	Robert Mc Gonigle  Revised query.
	**                                   AccuRev 3223, INC0346832, CCB #8068.
  **		11/04/2017	Robert Mc Gonigle  Added branches: 'AUSTRAL', 'HNGKAST', 'LABUAN', 'SINGAST', 'SNGLYD'.
	**                                   AccuRev 3451, INC0365921, CCB #8477.
  **		05/05/2017	Robert Mc Gonigle  Performance enhancement.
	**                                   AccuRev 3517, INC0369571, CCB #8585.
  **		01/14/2021	Tom Pickrell  Performance enhancement to use less memory
	******************************************************************************/
  
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50); 

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION;
            
                IF EXISTS ( SELECT  *
                    FROM    sys.objects
                    WHERE   object_id = OBJECT_ID(N'dbo.LOOKUP_DIS_SG_008_T1')
                            AND type IN ( N'U' ) ) 
                DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T1;
                
                IF EXISTS ( SELECT  *
                    FROM    sys.objects
                    WHERE   object_id = OBJECT_ID(N'dbo.LOOKUP_DIS_SG_008_T2')
                            AND type IN ( N'U' ) ) 
                DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T2;
                
                IF EXISTS ( SELECT  *
                    FROM    sys.objects
                    WHERE   object_id = OBJECT_ID(N'dbo.LOOKUP_DIS_SG_008_T3')
                            AND type IN ( N'U' ) ) 
                DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T3;
                
                IF EXISTS ( SELECT  *
                    FROM    sys.objects
                    WHERE   object_id = OBJECT_ID(N'dbo.LOOKUP_DIS_SG_008_T4')
                            AND type IN ( N'U' ) ) 
                DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T4;
                
                IF EXISTS ( SELECT  *
                    FROM    sys.objects
                    WHERE   object_id = OBJECT_ID(N'dbo.LOOKUP_DIS_SG_008_T5')
                            AND type IN ( N'U' ) ) 
                DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T5;
                
			SELECT  DISTINCT
					zuel.ELEDNO EndorsementNumber ,
					LTRIM(RTRIM(MAPORF)) COLLATE SQL_Latin1_General_CP1_CI_AS PolicyNumber ,
					EDW_Staging.dbo.udfOconv(zuel.ELELST) StartDate ,
					ELETCD EndorsementTypeCode ,
					ETETDS AS EndorsementTypeName ,
					zuel.ELELAN AuthorisedByCode ,
					SRNAME AuthorisedByName ,
					EDW_Staging.dbo.udfOconv(ELDTSE) AuthorisedDate ,
					zuma.MAMABN BranchCode
			INTO    edw_preprod.dbo.LOOKUP_DIS_SG_008_T1
			FROM    SRC_GENIUS_DB.rt.ZUMADF00_Master zuma WITH ( NOLOCK ) -- needs to be rt
					INNER JOIN SRC_GENIUS_DB.rt.ZUELDF00_EndorsementLog zuel WITH ( NOLOCK ) ON zuel.ELMANU = zuma.MAMANU
																		  AND zuel.ELMASE = zuma.MAMASE
					INNER JOIN SRC_GENIUS_DB.rt.ZASRDF00_User zasr WITH ( NOLOCK ) ON zasr.SRUSER = ELELAN
					INNER JOIN SRC_GENIUS_DB.rt.ZHETDF00_EndorsementType zhet WITH ( NOLOCK ) ON zhet.ETETCD = zuel.ELETCD
			WHERE   1 = 1
			AND zuma.MAMABN IN ( 'AUSTRAL', 'HNGKAST', 'LABUAN', 'SINGAST', 'SNGLYD' )
  
			SELECT  DISTINCT
					MAPORF ,
					MAMABN ,
					E0MABN ,
					E0EDNO ,
					--E3E0CD ,
					ZSE0.E0MANU + ZSE0.E0MASE + ZSE2.E2RKRS + ZSE2.E2SDSQ COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicyCode ,
					E0OGCU COLLATE SQL_Latin1_General_CP1_CI_AS AS GeniusCurrency ,
					CONVERT(VARCHAR(4), 2000
					+ CONVERT(INT, SUBSTRING(CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))), 2,
											 2))) + '/'
					+ RIGHT(CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))), 2)

																	COLLATE SQL_Latin1_General_CP1_CI_AS AS AccountingPeriod ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1)) Transdate ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1)) Entrydate ,
					SUM(E3E3A1) TransactionAmount ,
					GNS_Premium = SUM(CASE WHEN E3E4CD = 0
												AND ICRUREP.IAPRFG = 'Y' THEN E3E3A1
										   ELSE 0
									  END) ,
					GNS_Acq = SUM(CASE WHEN E3E4CD = 0
											AND IAAMCD IN ( 'BRK', 'NCB', 'PRG', 'MGT',
															'COM', 'LIO', 'LIN' )
									   THEN E3E3A1
									   ELSE 0
								  END) ,
					GNS_net = SUM(CASE WHEN E3E4CD = 0
											AND ICRUREP.IAPRFG = 'Y' THEN E3E3A1
									   ELSE 0
								  END)
					+ SUM(CASE WHEN E3E4CD = 0
									AND IAAMCD IN ( 'BRK', 'NCB', 'PRG', 'MGT', 'COM',
													'LIO', 'LIN' ) THEN E3E3A1
							   ELSE 0
						  END) ,
					authdates.AuthorisedDate ,
					authdates.AuthorisedByName
			INTO    edw_preprod.dbo.LOOKUP_DIS_SG_008_T2
			FROM    SRC_GENIUS_DB.rt.ZSE1DF00_StatisticsHeaderAC ZSE1
					INNER JOIN SRC_GENIUS_DB.rt.ZSE0DF00_StatisticsHeader ZSE0 ON ZSE1.E1E0CD = ZSE0.E0E0CD
					INNER JOIN SRC_GENIUS_DB.rt.ZUMADF00_Master zuma ON ZSE0.E0MANU = zuma.MAMANU
																		AND ZSE0.E0MASE = zuma.MAMASE
					INNER JOIN SRC_GENIUS_DB.rt.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD
					RIGHT JOIN SRC_GENIUS_DB.rt.ZSE3DF00_StatisticsAmount ZSE3 ON ZSE2.E2E2CD = ZSE3.E3E2CD
																		  AND ZSE2.E2E0CD = ZSE3.E3E0CD
					RIGHT JOIN SRC_GENIUS_DB.rt.ICRUREP_INCASRevenueCode ICRUREP ON ICRUREP.IAAMCD = ZSE3.E3AMCD
					LEFT JOIN edw_preprod.dbo.LOOKUP_DIS_SG_008_T1 authdates ON authdates.PolicyNumber = zuma.MAPORF
											   AND authdates.EndorsementNumber = ZSE0.E0EDNO
			WHERE   ZSE3.E3E3F1 <> N'2'
					AND E0MABN IN ( 'AUSTRAL', 'HNGKAST', 'LABUAN', 'SINGAST', 'SNGLYD' )
			GROUP BY MAPORF ,
					MAMABN ,
					E0MABN ,
					E0EDNO ,
					--E3E0CD ,
					ZSE0.E0MANU + ZSE0.E0MASE + ZSE2.E2RKRS + ZSE2.E2SDSQ COLLATE SQL_Latin1_General_CP1_CI_AS ,
					E0OGCU COLLATE SQL_Latin1_General_CP1_CI_AS ,
					CONVERT(VARCHAR(4), 2000
					+ CONVERT(INT, SUBSTRING(CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))), 2,
											 2))) + '/'
					+ RIGHT(CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))), 2)
																	--CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))) 
																	COLLATE SQL_Latin1_General_CP1_CI_AS ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1)) ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1)) ,
					authdates.AuthorisedDate ,
					authdates.AuthorisedByName ,
					ZSE2.E2RKRS ,
					ZSE2.E2SDSQ ;


			SELECT    LTRIM(RTRIM(m.MAPORF)) AS PolicyNumber ,
                      MIN(CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(el.ELDTSE))) AS date_first_seen
														-- needs to be rt
			into edw_preprod.dbo.LOOKUP_DIS_SG_008_T3
            FROM      SRC_GENIUS_DB.rt.ZUELDF00_EndorsementLog el WITH ( NOLOCK )
            INNER JOIN SRC_GENIUS_DB.rt.ZUMADF00_Master m WITH ( NOLOCK ) ON el.ELMANU = m.MAMANU AND el.ELMASE = m.MAMASE
            WHERE     LTRIM(RTRIM(el.ELEDNO)) = '000' AND CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(el.ELDTSE)) <> '01/01/1900'
            GROUP BY  LTRIM(RTRIM(m.MAPORF))

			SELECT    N8NACD BrokerCode ,
                      N8NUCD NameUsage ,
                      N8AT04 BrokerGeneral1 ,
                      er.Executive_in_charge AS ExecutiveResponsible
			into edw_preprod.dbo.LOOKUP_DIS_SG_008_T4
            FROM      SRC_GENIUS_DB.rt.ZNN8DF00_AdditionalDetails znn8 WITH ( NOLOCK )
            INNER JOIN EDW_PREPROD.dbo.VW_MDM_EXECUTIVE_IN_CHARGE er ON er.Premium_Broker_Agent = znn8.N8AT04 COLLATE Latin1_General_CI_AI
            WHERE     N8AV02 = 'aao'

			CREATE STATISTICS temp_DSG_report_1 ON edw_preprod.dbo.LOOKUP_DIS_SG_008_T2(PolicyCode);
			CREATE STATISTICS temp_DSG_report_2 ON edw_preprod.dbo.LOOKUP_DIS_SG_008_T2(AccountingPeriod);
			CREATE STATISTICS temp_DSG_report_3 ON edw_preprod.dbo.LOOKUP_DIS_SG_008_T2(GeniusCurrency);
			CREATE STATISTICS temp_DSG_report_4 ON edw_preprod.dbo.LOOKUP_DIS_SG_008_T3(PolicyNumber);
			CREATE STATISTICS temp_DSG_report_5 ON edw_preprod.dbo.LOOKUP_DIS_SG_008_T4(BrokerCode);

			SELECT  LTRIM(RTRIM(zuma.MABRNC)) COLLATE Latin1_General_CI_AI AgentCode ,
					LTRIM(RTRIM(znna_broker.NANANM)) AgentName ,
					LTRIM(RTRIM(zuma.MAPORF)) COLLATE Latin1_General_CI_AI Policy ,
					CASE WHEN zuma.MAMAI1 = '1'
						 THEN CASE WHEN zuma.MAMA3V = 'Y'
								   THEN LEFT(zuma.MAPORF, CHARINDEX('/', zuma.MAPORF))
										+ REPLICATE('0',
													3
													- LEN(CONVERT(VARCHAR(3), CONVERT(INT, RIGHT(RTRIM(zuma.MAPORF),
																		  3)) - 1)))
										+ CONVERT(VARCHAR(3), CONVERT(INT, RIGHT(RTRIM(zuma.MAPORF),
																		  3)) - 1)
								   ELSE ''
							  END
						 ELSE ''
					END Prvpol ,
					LTRIM(RTRIM(znna_insured.NANANM)) Insured ,
					ISNULL(c2.C2C2DS, c1.C1C1DS) PolType ,
					ISNULL(aa.AAAADS, insuredcountry.AAAADS) Country ,
					c1.C1C1DS Class ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAICDT)) InceptionDate ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAEKDT)) ExpiryDate ,
					zuma.MASSCD Status ,
					zhrt.RTSSDS StatusDesc ,
					'Y' SpecialtyBusiness ,
					CASE WHEN zuma.MAMA3V = 'Y' THEN 'Renewal'
						 ELSE 'New'
					END NewRenewal ,
					'Non-RF' ReverseFlow ,
					CASE WHEN zuma.MAMA1V = 'D' THEN 'Yes'
						 ELSE 'No'
					END DirectAssumed ,
					CASE WHEN zuma.MAMAI1 = '1' THEN 'Policy'
						 ELSE 'Quote'
					END PolicyRecordType ,
					ISNULL(trx.GNS_Premium, 0) GWP ,
					ISNULL(trx.GNS_net, 0) NWP ,
					ISNULL(trx.Transdate,
						   CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MADTLU))) Transdate ,
					ISNULL(trx.Entrydate,
						   CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MADTLU))) Entrydate ,
					ISNULL(zasr.SRUSER, '-9999') AS AccHandler_Code ,
					ISNULL(zasr.SRNAME, 'Uncoded') AS AccHandler ,
					ISNULL(moc.ORIG_CURR_CD, 'N/A') OriginalCurrencyCode ,
					ISNULL(trx.AccountingPeriod, 'N/A') AccountingPeriod ,
					ISNULL(lgc.ExchangeRate, lgc_current.ExchangeRate) ExchangeRateToUSD ,
					CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD' THEN 1
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
						 THEN 1 / ISNULL(lgc_sgd.ExchangeRate,
										 lgc_sgd_current.ExchangeRate)
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
						 ELSE ( ISNULL(lgc.ExchangeRate, lgc_current.ExchangeRate) ) * ( 1
																		  / ISNULL(lgc_sgd.ExchangeRate,
																		  lgc_sgd_current.ExchangeRate) )
					END ExchangeRateToSGD ,
					CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD'
						 THEN ISNULL(trx.GNS_Premium, 0)
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
						 THEN ISNULL(trx.GNS_Premium, 0) * ( 1
															 / ISNULL(lgc_sgd.ExchangeRate,
																	  lgc_sgd_current.ExchangeRate) )
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
						 ELSE ISNULL(trx.GNS_Premium, 0) * ( ISNULL(lgc.ExchangeRate,
																	lgc_current.ExchangeRate) )
							  * ( 1 / ISNULL(lgc_sgd.ExchangeRate,
											 lgc_sgd_current.ExchangeRate) )
					END GWP_ConvertedtoSGD ,
					CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD'
						 THEN ISNULL(trx.GNS_net, 0)
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
						 THEN ISNULL(trx.GNS_net, 0) * ( 1 / ISNULL(lgc_sgd.ExchangeRate,
																	lgc_sgd_current.ExchangeRate) )
						 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
						 ELSE ISNULL(trx.GNS_net, 0) * ( ISNULL(lgc.ExchangeRate,
																lgc_current.ExchangeRate) )
							  * ( 1 / ISNULL(lgc_sgd.ExchangeRate,
											 lgc_sgd_current.ExchangeRate) )
					END NWP_ConvertedtoSGD ,
					zasr_uw.DPDPDS UWName ,
					ISNULL(znna_bco.NANANM, 'Untom.quinncoded') AS BrokerContact ,
					CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAMAWD)) WrittenDate ,
					datefs.date_first_seen AS datefirstseen ,
					trx.AuthorisedDate ,
					trx.AuthorisedByName ,
					ISNULL(trx.E0EDNO, '000') EndorsementNumber ,
					ISNULL(execincharge.ExecutiveResponsible, 'N/A') [ExecutiveResponsible] ,
					bbn.BranchName
			INTO    edw_preprod.dbo.LOOKUP_DIS_SG_008_T5
			FROM    SRC_GENIUS_DB.rt.ZUMADF00_Master zuma WITH ( NOLOCK )
					LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings bbn ON bbn.Branch = MAMABN
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZUSFDF00_SectionDetail zusf WITH ( NOLOCK ) ON zuma.MAMANU = zusf.SFMANU
																		  AND zuma.MAMASE = zusf.SFMASE
																		  AND SFSFMT <> 'POL'
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_broker WITH ( NOLOCK ) ON znna_broker.NANACD = zuma.MABRNC
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_insured WITH ( NOLOCK ) ON znna_insured.NANACD = zuma.MAPNSN
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNZDF00_NametoAddress znnz WITH ( NOLOCK ) ON znnz.NZNACD = znna_insured.NANACD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNAQDF00_AddressHeader znaq WITH ( NOLOCK ) ON znaq.AQADCD = znnz.NZADCD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHRTDF00_MasterStatus zhrt WITH ( NOLOCK ) ON zhrt.RTSSCD = zuma.MASSCD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHAADF00_Area aa WITH ( NOLOCK ) ON aa.AAAACD = zusf.SFA2CD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHAADF00_Area insuredcountry WITH ( NOLOCK ) ON insuredcountry.AAAACD = znaq.AQA2CD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHC1DF00_Class1 c1 WITH ( NOLOCK ) ON c1.C1C1CD = zusf.SFC1CD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHC2DF00_Class2 c2 WITH ( NOLOCK ) ON c2.C2C2CD = zusf.SFC2CD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZASRDF00_User zasr WITH ( NOLOCK ) ON zasr.SRUSER = zuma.MAMALU
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHDPDF00_Department zasr_uw WITH ( NOLOCK ) ON zasr_uw.DPDPCD = zuma.MADPCD
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZUNIDF00_NameInvolvement zuni_bco
					WITH ( NOLOCK ) ON zuni_bco.NIMANU = zuma.MAMANU
									   AND zuni_bco.NIMASE = MAMASE
									   AND zuni_bco.NINUCD = 'BCO'
					LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_bco WITH ( NOLOCK ) ON znna_bco.NANACD = zuni_bco.NINACD
					LEFT OUTER JOIN edw_preprod.dbo.LOOKUP_DIS_SG_008_T2 trx ON trx.PolicyCode = zuma.MAMANU + zuma.MAMASE + zusf.SFRKRS + zusf.SFSDSQ
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = trx.GeniusCurrency COLLATE DATABASE_DEFAULT
					LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc ON lgc.ISOCode = moc.ORIG_CURR_CD
																		  AND lgc.JoinMonth = trx.AccountingPeriod
                                                              
										--For future dated transactions, we should use the current exchange rate                                  
					LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_current ON lgc_current.ISOCode = moc.ORIG_CURR_CD
																		  AND lgc_current.ExchangeRateDate = '*CURRENT'
					LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_sgd ON lgc_sgd.ISOCode = 'SGD'
																		  AND lgc_sgd.JoinMonth = trx.AccountingPeriod
                                                              
										--For future dated transactions, we should use the current exchange rate                                  
					LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_sgd_current ON lgc_sgd_current.ISOCode = 'SGD'
																		  AND lgc_sgd_current.ExchangeRateDate = '*CURRENT'
					LEFT OUTER JOIN edw_preprod.dbo.LOOKUP_DIS_SG_008_T3 datefs ON LTRIM(RTRIM(zuma.MAPORF)) = datefs.PolicyNumber
					LEFT OUTER JOIN edw_preprod.dbo.LOOKUP_DIS_SG_008_T4 execincharge ON zuma.MABRNC = execincharge.BrokerCode
			WHERE   zuma.MAMABN IN ( 'AUSTRAL', 'HNGKAST', 'LABUAN', 'SINGAST', 'SNGLYD' )
            
            TRUNCATE TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008;

            INSERT INTO edw_preprod.dbo.LOOKUP_DIS_SG_008
                    ( [AgentCode] ,
                      [AgentName] ,
                      [Policy] ,
                      [Prvpol] ,
                      [Insured] ,
                      [PolType] ,
                      [Country] ,
                      [Class] ,
                      [InceptionDate] ,
                      [ExpiryDate] ,
                      [Status] ,
                      [StatusDesc] ,
                      [SpecialtyBusiness] ,
                      [NewRenewal] ,
                      [ReverseFlow] ,
                      [DirectAssumed] ,
                      [PolicyRecordType] ,
                      [GWP] ,
                      [NWP] ,
                      [Transdate] ,
                      [Entrydate] ,
                      [AccHandler_Code] ,
                      [AccHandler] ,
                      [OriginalCurrencyCode] ,
                      [AccountingPeriod] ,
                      [ExchangeRateToUSD] ,
                      [ExchangeRateToSGD] ,
                      [GWP_ConvertedtoSGD] ,
                      [NWP_ConvertedtoSGD] ,
                      [UWName] ,
                      [BrokerContact] ,
                      [WrittenDate] ,
                      [datefirstseen] ,
                      [AuthorisedDate] ,
                      [AuthorisedByName] ,
                      [EndorsementNumber] ,
                      [ExecutiveResponsible] ,
                      BranchName
			        )
			SELECT DISTINCT  
					AgentCode ,
					AgentName ,
					Policy ,
					Prvpol ,
					Insured ,
					PolType ,
					Country ,
					Class ,
					InceptionDate ,
					ExpiryDate ,
					Status ,
					StatusDesc ,
					SpecialtyBusiness ,
					NewRenewal ,
					ReverseFlow ,
					DirectAssumed ,
					PolicyRecordType ,
					GWP ,
					NWP ,
					Transdate ,
					Entrydate ,
					AccHandler_Code ,
					AccHandler ,
					OriginalCurrencyCode ,
					AccountingPeriod ,
					ExchangeRateToUSD ,
					ExchangeRateToSGD ,
					GWP_ConvertedtoSGD ,
					NWP_ConvertedtoSGD ,
					UWName ,
					BrokerContact ,
					WrittenDate ,
					datefirstseen ,
					AuthorisedDate ,
					AuthorisedByName ,
					EndorsementNumber ,
					ExecutiveResponsible ,
					BranchName
			FROM edw_preprod.dbo.LOOKUP_DIS_SG_008_T5;

            DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T1;
            DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T2;
            DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T3;
            DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T4;
            DROP TABLE edw_preprod.dbo.LOOKUP_DIS_SG_008_T5;


		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = COUNT(*)
            FROM    dbo.LOOKUP_DIS_SG_008 (NOLOCK);

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;									
							

            COMMIT TRANSACTION; 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.LOOKUP_DIS_SG_008 between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	

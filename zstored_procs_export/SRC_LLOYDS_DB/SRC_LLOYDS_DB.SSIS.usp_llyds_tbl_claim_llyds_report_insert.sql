-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_tbl_claim_llyds_report_insert


CREATE PROCEDURE [SSIS].[usp_llyds_tbl_claim_llyds_report_insert]
AS /*****************************************************************************
	**		Name:	SSIS.usp_llyds_tbl_claim_llyds_report_insert
	**		Desc:	Insert Lloyds Claim data from TBL_CLAIM_LLYDS_REPORT from TBL_CLAIM_LLYDS
	**		Tables:  
					TBL_CLAIM_LLYDS_REPORT	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		08/17/2011	Rohit Motiani	Initial Version
	**		09/29/2011  Rohit Motiani	Removed internally processed claims for contracts that have 
										externally processed claims as they are for information purpose only
	**		09/28/2012	Simon Assender	Changed the distinct select to use a group by so we could have document_number taken into account	
	**		04/10/2012	Simon Assender	Removed manual hacks due to Creation script being altered to eliminate the need for them. With Paul Creedon													
	**		11/12/2012	Tom Quinn		Added Genius claims
	**		02/07/2013	Paul Creedon	Added update from branch
	**		19/08/2014	Kevin Broderick	Added fields accounting_period_key, accounting_period_date, insert_datetime
	**		02/20/2014	Tom Quinn		AWAL Logic
	**		10/02/2017	Kevin Broderick	Adding left join to ZKT7DF00 for GNS source insert.
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
        
        TRUNCATE TABLE EDW_PREPROD.LLOYDS.TBL_CLAIM_LLYDS_REPORT
				
        INSERT  INTO EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT
                ( PolicySource ,
                  BusinessType ,
                  ClaimsReference ,
                  PolicyNumber ,
                  PolicySectionReference ,
                  EventCode ,
                  DateClaimAdvised ,
                  TotalOutstandingSettlement ,
                  TotalOutstandingOriginal ,
                  TotalOutstandingUSD ,
                  TotalPaidSettlement ,
                  TotalPaidOriginal ,
                  TotalPaidUSD ,
                  TotalIncurredSettlement ,
                  TotalIncurredOriginal ,
                  TotalIncurredUSD ,
                  SettROE ,
                  SettCurrCode ,
                  PaidROEOrig ,
                  OrigCurrCode ,
                  ReserveROEOrig ,
                  ReserveCurrCode ,
                  ReserveROESett ,
                  ClaimMovementDate ,
                  RIOverride ,
                  AuthNetLossAndALAEPaid ,
                  LAE ,
                  LAEUSD ,
                  TotalOutstandingSettlementCeded ,
                  TotalOutstandingOriginalCeded ,
                  TotalOutstandingUSDCeded ,
                  TotalPaidSettlementCeded ,
                  TotalPaidOriginalCeded ,
                  TotalPaidUSDCeded ,
                  TotalIncurredSettlementCeded ,
                  TotalIncurredOriginalCeded ,
                  TotalIncurredUSDCeded ,
                  RIOverrideCeded ,
                  AuthNetLossAndALAEPaidCeded ,
                  LAECeded ,
                  T2Code ,
                  T9Code ,
                  LOB ,
                  RCC ,
                  YOA ,
                  CatCode ,
                  COB ,
                  Broker ,
                  Assured ,
                  DateOfLoss ,
                  TBACode ,
                  SeverityCode ,
                  SignedLinePercent ,
                  GrossWrittenPremiumUSDReporting ,
                  PaymentTypeCode ,
                  TIRSROECurrCodeSett ,
                  TIRSROECurrCodeOrig ,
                  TIRSROECurrCodeReserve ,
                  LossDescription ,
				  ReportingOffice ,
			      ClaimNature ,
                  ClaimsProcessedFlag ,
                  claim_handler ,
                  claim_status ,
                  accounting_period_key ,
                  accounting_period_date ,
                  insert_datetime
					
                )
                SELECT  PolicySource ,
                        BusinessType ,
                        ClaimsReference ,
                        PolicyNumber ,
                        PolicySectionReference ,
                        EventCode ,
                        DateClaimAdvised ,
                        TotalOutstandingSettlement ,
                        TotalOutstandingOriginal ,
                        TotalOutstandingUSD ,
                        TotalPaidSettlement ,
                        TotalPaidOriginal ,
                        TotalPaidUSD ,
                        TotalIncurredSettlement ,
                        TotalIncurredOriginal ,
                        TotalIncurredUSD ,
                        SettROE ,
                        SettCurrCode ,
                        PaidROEOrig ,
                        OrigCurrCode ,
                        ReserveROEOrig ,
                        ReserveCurrCode ,
                        ReserveROESett ,
                        ClaimMovementDate ,
                        RIOverride ,
                        AuthNetLossAndALAEPaid ,
                        CASE WHEN PaymentTypeCode = 'Indemnity'
                             THEN IndemnityTIRSOriginal
                             ELSE LAE
                        END AS LAE ,
                        CASE WHEN PaymentTypeCode = 'Indemnity'
                             THEN IndemnityTIRSUSD
                             ELSE LAEUSD
                        END AS LAEUSD ,
                        TotalOutstandingSettlementCeded ,
                        TotalOutstandingOriginalCeded ,
                        TotalOutstandingUSDCeded ,
                        TotalPaidSettlementCeded ,
                        TotalPaidOriginalCeded ,
                        TotalPaidUSDCeded ,
                        TotalIncurredSettlementCeded ,
                        TotalIncurredOriginalCeded ,
                        TotalIncurredUSDCeded ,
                        RIOverrideCeded ,
                        AuthNetLossAndALAEPaidCeded ,
                        LAECeded ,
                        T2Code ,
                        T9Code ,
                        LOB ,
                        ISNULL(RCC, '') AS RCC ,
                        ISNULL(YOA, '') AS YOA ,
                        CatCode ,
                        COB ,
                        Broker ,
                        Assured ,
                        DateOfLoss ,
                        TBACode ,
                        SeverityCode ,
                        SignedLinePercent ,
                        0 AS GrossWrittenPremiumUSDReporting ,
                        PaymentTypeCode ,
                        TIRSCurrencyCodeSett ,
                        TIRSCurrencyCodeOrig ,
                        TIRSCurrencyCodeReserve ,
                        LossDescription ,
						ReportingOffice ,
						ClaimNature ,
                        ClaimsProcessedFlag ,
                        claim_handler ,
                        claim_status ,
                        accounting_period_key ,
                        accounting_period_date ,
                        insert_datetime
                FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
					LEFT JOIN (SELECT DISTINCT
										clm.TIRS_CLM_NAME AS ClaimName ,
										clm.RPRT_OFF_NAME AS ReportingOffice ,
										clm.CLM_NTR_NAME AS ClaimNature ,
										clm.LOSS_DESC_TEXT AS ClaimLossDescription 
								FROM    EDW_PREPROD.dbo.MAP_TIRS_CLM clm
								WHERE   clm.START_DATE <= GETDATE()
										AND clm.END_DATE > GETDATE()) clm ON clm.ClaimName = ClaimsReference
                WHERE   1 = 1
                        AND ClaimsReference NOT IN (
                        SELECT  ClaimsReference
                        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS CR
                        WHERE   EXISTS ( SELECT 1
                                         FROM   EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS CRINNER
                                         WHERE  CRINNER.PolicyNumber = CR.PolicyNumber
                                                AND CRINNER.ClaimsReference = 'NA' --external claims
								   )
                                AND CR.ClaimsReference <> 'NA' ) ---exclude internal claim references for externally processed claims as these are informational only
                GROUP BY PolicySource ,
                        BusinessType ,
                        ClaimsReference ,
                        PolicyNumber ,
                        PolicySectionReference ,
                        EventCode ,
                        DateClaimAdvised ,
                        TotalOutstandingSettlement ,
                        TotalOutstandingOriginal ,
                        TotalOutstandingUSD ,
                        TotalPaidSettlement ,
                        TotalPaidOriginal ,
                        TotalPaidUSD ,
                        TotalIncurredSettlement ,
                        TotalIncurredOriginal ,
                        TotalIncurredUSD ,
                        SettROE ,
                        SettCurrCode ,
                        PaidROEOrig ,
                        OrigCurrCode ,
                        ReserveROEOrig ,
                        ReserveCurrCode ,
                        ReserveROESett ,
                        ClaimMovementDate ,
                        RIOverride ,
                        AuthNetLossAndALAEPaid ,
                        CASE WHEN PaymentTypeCode = 'Indemnity'
                             THEN IndemnityTIRSOriginal
                             ELSE LAE
                        END ,
                        CASE WHEN PaymentTypeCode = 'Indemnity'
                             THEN IndemnityTIRSUSD
                             ELSE LAEUSD
                        END ,
                        TotalOutstandingSettlementCeded ,
                        TotalOutstandingOriginalCeded ,
                        TotalOutstandingUSDCeded ,
                        TotalPaidSettlementCeded ,
                        TotalPaidOriginalCeded ,
                        TotalPaidUSDCeded ,
                        TotalIncurredSettlementCeded ,
                        TotalIncurredOriginalCeded ,
                        TotalIncurredUSDCeded ,
                        RIOverrideCeded ,
                        AuthNetLossAndALAEPaidCeded ,
                        LAECeded ,
                        T2Code ,
                        T9Code ,
                        LOB ,
                        RCC ,
                        YOA ,
                        CatCode ,
                        COB ,
                        Broker ,
                        Assured ,
                        DateOfLoss ,
                        TBACode ,
                        SeverityCode ,
                        SignedLinePercent ,
                        GrossWrittenPremiumUSDReporting ,
                        PaymentTypeCode ,
                        TIRSCurrencyCodeSett ,
                        TIRSCurrencyCodeOrig ,
                        TIRSCurrencyCodeReserve ,
                        ClaimsProcessedFlag ,
                        document_number ,
                        claim_handler ,
                        claim_status ,
                        accounting_period_key ,
                        accounting_period_date ,
                        insert_datetime ,
						ReportingOffice ,
						ClaimNature ,
						ClaimLossDescription ,
						LossDescription

		;WITH ct AS (
                     SELECT   *
               FROM     SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa -- Master (Policy) 
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zkfa.FAFANU = zuma.MAMANU
                                                              AND zkfa.FAFASE = zuma.MAMASE
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection zkfb ON zkfb.FBFANO = zkfa.FAFANO
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader zkg0 ON zkfb.FBFANO = zkg0.G0FANO
                                                              AND zkfb.FBFBCD = zkg0.G0FBCD
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount zkg3 ON zkg3.G3FANO = zkg0.G0FANO
                                                              AND zkg3.G3FBCD = zkg0.G0FBCD
                                                              AND zkg3.G3F3CD = zkg0.G0F3CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKFODF00_ClaimMovementType2 mt ON mt.FOFOCD = G3G3M2
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZKT8DF00_User ZKT8 ON ZKT7.T7T8ID = ZKT8.T8T8ID ON zkg3.G3FANO = ZKT7.T7FANO
                                                              AND zkg3.G3FBCD = ZKT7.T7FBCD
                                                              AND zkg3.G3F3CD = ZKT7.T7F3CD
                        INNER JOIN Insight.dbo.accounting_periods ap ON ap.accounting_period_code = CONVERT(NVARCHAR(2), 19
                                                              + CONVERT(INT, LEFT(CONVERT(NVARCHAR(7), G0F3RP),
                                                              1)))
                                                              + SUBSTRING(CONVERT(NVARCHAR(5), G0F3RP),
                                                              2, 2) + '/'
                                                              + SUBSTRING(CONVERT(NVARCHAR(5), G0F3RP),
                                                              4, 2)
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name handler ON handler.NANACD = FAFAHC
              )

		, lkp AS (
			SELECT DISTINCT PolicyNumber ,
				SectionReference ,
				T2Code ,
				T9Code ,
				CAST(Class AS VARCHAR(50)) AS LOB,
				ISNULL(RiskCode,'') AS RCC,
				YOA ,
				COB ,
				CAST(BrokerCompany AS VARCHAR(30)) AS Broker,
				CAST(AssuredCompany AS VARCHAR(30)) AS Assured,
				SignedLinePercent 
			FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
		)

        INSERT  INTO EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT
                ( PolicySource ,
                  BusinessType ,
                  ClaimsReference ,
                  PolicyNumber ,
                  PolicySectionReference ,
                  EventCode ,
                  DateClaimAdvised ,
                  TotalOutstandingSettlement ,
                  TotalOutstandingOriginal ,
                  TotalOutstandingUSD ,
                  TotalPaidSettlement ,
                  TotalPaidOriginal ,
                  TotalPaidUSD ,
                  TotalIncurredSettlement ,
                  TotalIncurredOriginal ,
                  TotalIncurredUSD ,
                  SettROE ,
                  SettCurrCode ,
                  PaidROEOrig ,
                  OrigCurrCode ,
                  ReserveROEOrig ,
                  ReserveCurrCode ,
                  ReserveROESett ,
                  ClaimMovementDate ,
                  RIOverride ,
                  AuthNetLossAndALAEPaid ,
                  LAE ,
                  LAEUSD ,
                  TotalOutstandingSettlementCeded ,
                  TotalOutstandingOriginalCeded ,
                  TotalOutstandingUSDCeded ,
                  TotalPaidSettlementCeded ,
                  TotalPaidOriginalCeded ,
                  TotalPaidUSDCeded ,
                  TotalIncurredSettlementCeded ,
                  TotalIncurredOriginalCeded ,
                  TotalIncurredUSDCeded ,
                  RIOverrideCeded ,
                  AuthNetLossAndALAEPaidCeded ,
                  LAECeded ,
                  T2Code ,
                  T9Code ,
                  LOB ,
                  RCC ,
                  YOA ,
                  CatCode ,
                  COB ,
                  Broker ,
                  Assured ,
                  DateOfLoss ,
                  TBACode ,
                  SeverityCode ,
                  SignedLinePercent ,
                  GrossWrittenPremiumUSDReporting ,
                  PaymentTypeCode ,
                  TIRSROECurrCodeSett ,
                  TIRSROECurrCodeOrig ,
                  TIRSROECurrCodeReserve ,
                  LossDescription ,
                  ClaimsProcessedFlag ,
                  claim_handler ,
                  claim_status ,
                  accounting_period_key ,
                  accounting_period_date ,
                  insert_datetime
		
                )
                SELECT  DISTINCT 'GENIUS' AS PolicySource ,
					'Direct' AS BusinessType ,
					CASE WHEN FAFAMR IS NULL
						THEN 'Not Applicable'
						ELSE FAFAMR
					END AS ClaimsReference ,
					RTRIM(zuma.maporf) AS PolicyNumber ,
					RTRIM(SFMANU) + RTRIM(SFMASE) + RTRIM(SFRKRS)
					+ RTRIM(SFSDSQ) AS PolicySectionReference ,
					EventCode = FAFA1C + FAFA2C + fafa3c ,
					DateClaimAdvised = CASE WHEN fafada = '0'
											THEN '1900-01-01 00:00:00.000'
											ELSE '20'
													+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafada),
															2, 6))), 2)
													+ '-'
													+ LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafada),
															2, 6))), 4), 2)
													+ '-'
													+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafada),
															2, 6))), 2)
													+ ' 00:00:00.000'
										END ,
					TotalOutstandingSettlement = -CASE WHEN ct.G0G0RI = ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
														THEN ct.G3F8MO
														ELSE 0
													END ,
					TotalOutstandingOriginal = -CASE WHEN ct.G0G0RI = ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
														THEN ct.G3F8MO
														ELSE 0
												END ,
					TotalOutstandingUSD = -CASE WHEN ct.G0G0RI = ''
														AND ct.G3G3PO = '0'
														AND ct.G0G0P2 NOT IN (
														'3', '5' )
														AND ct.G3G3P2 = ''
														AND ct.G3GGOT = '1'
												THEN ct.G3F8MB
												ELSE 0
											END ,
					TotalPaidSettlement = -CASE WHEN ct.G0G0RI = ''
														AND ct.G3G3PO = '1'
														AND ct.G0CTHA <> '2'
												THEN ct.G3F8TO
												ELSE 0
											END ,
					TotalPaidOriginal = -CASE WHEN ct.G0G0RI = ''
													AND ct.G3G3PO = '1'
													AND ct.G0CTHA <> '2'
												THEN ct.G3F8TO
												ELSE 0
											END ,
					TotalPaidUSD = -CASE WHEN ct.G0G0RI = ''
												AND ct.G3G3PO = '1'
												AND ct.G0CTHA <> '2'
											THEN ct.G3F8TB
											ELSE 0
									END ,
					TotalIncurredSettlement = -CASE WHEN ct.G0G0RI = ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
													THEN ct.G3F8MO
													ELSE 0
												END
					+ CASE WHEN ct.G0G0RI = ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TO
							ELSE 0
						END ,
					TotalIncurredOriginal = -CASE WHEN ct.G0G0RI = ''
														AND ct.G3G3PO = '0'
														AND ct.G0G0P2 NOT IN (
														'3', '5' )
														AND ct.G3G3P2 = ''
														AND ct.G3GGOT = '1'
													THEN ct.G3F8MO
													ELSE 0
												END
					+ CASE WHEN ct.G0G0RI = ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TO
							ELSE 0
						END ,
					TotalIncurredUSD = -CASE WHEN ct.G0G0RI = ''
													AND ct.G3G3PO = '0'
													AND ct.G0G0P2 NOT IN (
													'3', '5' )
													AND ct.G3G3P2 = ''
													AND ct.G3GGOT = '1'
												THEN ct.G3F8MB
												ELSE 0
										END
					+ CASE WHEN ct.G0G0RI = ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TB
							ELSE 0
						END ,
					SettROE = CAST(G0F3OA AS DECIMAL(15, 8)) ,
					SettCurrCode = G0F3OC ,
					PaidROEOrig = CAST(G0F3OA AS DECIMAL(15, 8)) ,
					OrigCurrCode = G0F3OC ,
					ReserveROEOrig = CAST(G0F3OA AS DECIMAL(15, 8)) ,
					ReserveCurrCode = G0F3OC ,
					ReserveROESett = CAST(G0F3OA AS DECIMAL(15, 8)) ,
					ClaimMovementDate = CASE WHEN ct.G0F3TD = '0'
												THEN '1900-01-01 00:00:00.000'
												ELSE '20'
													+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD),
															2, 6))), 2)
													+ '-'
													+ LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD),
															2, 6))), 4), 2)
													+ '-'
													+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD),
															2, 6))), 2)
													+ ' 00:00:00.000'
										END ,
					RIOverride = 0 ,
					AuthNetLossAndALAEPaid = 0 ,
					LAE = 0 ,
					LAEUSD = 0 ,
					TotalOutstandingSettlementCeded = CASE
															WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
															AND G3E3F1 <> '2'
															THEN ct.G3F8MO
															ELSE 0
														END ,
					TotalOutstandingOriginalCeded = CASE WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
															AND G3E3F1 <> '2'
															THEN ct.G3F8MO
															ELSE 0
													END ,
					TotalOutstandingUSDCeded = CASE WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
															AND G3E3F1 <> '2'
													THEN ct.G3F8MB
													ELSE 0
												END ,
					TotalPaidSettlementCeded = CASE WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '1'
															AND ct.G0CTHA <> '2'
													THEN ct.G3F8TO
													ELSE 0
												END ,
					TotalPaidOriginalCeded = CASE WHEN ct.G0G0RI <> ''
														AND ct.G3G3PO = '1'
														AND ct.G0CTHA <> '2'
													THEN ct.G3F8TO
													ELSE 0
												END ,
					TotalPaidUSDCeded = CASE WHEN ct.G0G0RI <> ''
													AND ct.G3G3PO = '1'
													AND ct.G0CTHA <> '2'
												THEN ct.G3F8TB
												ELSE 0
										END ,
					TotalIncurredSettlementCeded = CASE WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
															AND G3E3F1 <> '2'
														THEN ct.G3F8MO
														ELSE 0
													END
					+ CASE WHEN ct.G0G0RI <> ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TO
							ELSE 0
						END ,
					TotalIncurredOriginalCeded = CASE WHEN ct.G0G0RI <> ''
															AND ct.G3G3PO = '0'
															AND ct.G0G0P2 NOT IN (
															'3', '5' )
															AND ct.G3G3P2 = ''
															AND ct.G3GGOT = '1'
															AND G3E3F1 <> '2'
														THEN ct.G3F8MO
														ELSE 0
													END
					+ CASE WHEN ct.G0G0RI <> ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TO
							ELSE 0
						END ,
					TotalIncurredUSDCeded = CASE WHEN ct.G0G0RI <> ''
														AND ct.G3G3PO = '0'
														AND ct.G0G0P2 NOT IN (
														'3', '5' )
														AND ct.G3G3P2 = ''
														AND ct.G3GGOT = '1'
														AND G3E3F1 <> '2'
													THEN ct.G3F8MB
													ELSE 0
											END
					+ CASE WHEN ct.G0G0RI <> ''
								AND ct.G3G3PO = '1'
								AND ct.G0CTHA <> '2' THEN ct.G3F8TB
							ELSE 0
						END ,
					RIOverrideCeded = 0 ,
					AuthNetLossAndALAEPaidCeded = 0 ,
					LAECeded = 0 ,
					T2Code = lkp.T2Code ,
					T9Code = lkp.T9Code ,
					LOB = CAST(lkp.LOB AS VARCHAR(50)) ,
					RCC = ISNULL(lkp.RCC,'') ,
					YOA = ISNULL(lkp.YOA, '') ,
					CatCode = FAFA1C + FAFA2C + fafa3c ,
					COB = lkp.COB ,
					Broker = CAST(lkp.Broker AS VARCHAR(30)) ,
					Assured = CAST(lkp.Assured AS VARCHAR(30)) ,
					DateOfLoss = CASE WHEN fafadl = '0' THEN '01/01/1900'
										ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafadl),
															2, 6))), 4), 2)
											+ '/'
											+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafadl),
															2, 6))), 2)
											+ '/20'
											+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fafadl),
															2, 6))), 2)
									END ,
					TBACode = NULL ,
					SeverityCode = FAFAV4 ,
					SignedLinePercent = lkp.SignedLinePercent ,
					GrossWrittenPremiumUSDReporting = 0 , --lkp.Written_Premium_USD_Reporting ,
					PaymentTypeCode = FOFODS ,
					TIRSROECurrCodeSett = G0F3OC ,
					TIRSROECurrCodeOrig = G0F3OC ,
					TIRSROECurrCodeReserve = G0F3OC ,
					LossDescription = CASE WHEN LTRIM(RTRIM(FAFA1C
															+ FAFA2C
															+ fafa3c)) = ''
											THEN 'Uncoded'
											ELSE 'CAT HERE'
										END ,
					ClaimsProcessedFlag = '' ,
					claim_handler = ct.NANANM ,
					claim_status = CASE RIGHT(FAFAMS, 1)
										WHEN 0 THEN 'Incomplete'
										WHEN 1 THEN 'Active'
										WHEN 2 THEN 'Reopened - Active'
										WHEN 4 THEN 'Finalised'
										WHEN 3 THEN 'Reopened -Incomplete'
										WHEN 5 THEN 'First & Final'
										WHEN 6 THEN 'U/A Now Attached'
									END ,
					accounting_period_key = ct.accounting_period_key ,		-- ctDF00.G0F3RP 
					accounting_period_date = ct.accounting_period_start_date ,
					insert_datetime = CONVERT(NVARCHAR(2), 19
					+ CONVERT(INT, LEFT(CONVERT(NVARCHAR(7), G0F3TD), 1)))
					+ SUBSTRING(CONVERT(NVARCHAR(7), G0F3TD), 2, 2) + '-'
					+ SUBSTRING(CONVERT(NVARCHAR(7), G0F3TD), 4, 2) + '-'
					+ SUBSTRING(CONVERT(NVARCHAR(7), G0F3TD), 6, 2)			-- ctDF00.G0F3TD
                FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
					INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail sd 
						ON zuma.MAMANU = sd.SFMANU
						AND zuma.MAMASE = sd.SFMASE
					LEFT JOIN lkp 
						ON lkp.PolicyNumber = MAPORF COLLATE DATABASE_DEFAULT
						AND lkp.SectionReference = RTRIM(SFMANU) + RTRIM(SFMASE) + RTRIM(SFRKRS) + RTRIM(SFSDSQ) COLLATE DATABASE_DEFAULT
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name assrd 
						ON assrd.NANACD = MAPNSN
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name brk 
						ON brk.NANACD = MABRNC	
					LEFT JOIN ct ON ct.FBFBMN = sd.SFMANU
                            AND ct.FBFBMS = sd.SFMASE
                            AND ct.FBFBSS = sd.SFRKRS
                            AND ct.FBFBSD = sd.SFSDSQ

				WHERE   ZUMA.MACNCD IN ( 'AWLL', 'AWAL' )
				AND		G0MANU IS NOT NULL
	
		--pc 7-feb-2013 update to populate branch
        UPDATE  claims
        SET     branch = lkp.branch
        FROM    edw_preprod.lloyds.TBL_CLAIM_LLYDS_REPORT claims
                JOIN edw_preprod.dbo.lookup_lloyds_openbox lkp ON claims.PolicyNumber = lkp.policynumber;
		
		--pc 18-mar-2014 update to populate lloyds slip leader and awac pos
        UPDATE  edw_preprod.lloyds.TBL_CLAIM_LLYDS_REPORT
        SET     lead_syndicate_no = cbl.sBureauLeaderName ,
                lead_syndicate_name = cn.sContactReference ,
                awac_claim_line_no = cbl.nBureauLineNumber
        FROM    edw_preprod.lloyds.TBL_CLAIM_LLYDS_REPORT tcl
                INNER JOIN src_lloyds_db.dbo.Claim c ON tcl.claimsreference = c.sClaimReference COLLATE SQL_Latin1_General_CP1_CI_AS
                INNER JOIN src_lloyds_db.dbo.ClaimBureauLloyds cbl ON c.lClaimKey = cbl.lClaimKey
                INNER JOIN src_lloyds_db.dbo.Contact cn ON c.lclaimleaderkey = cn.lContactKey
        WHERE   tcl.policysource = 'OPENBOX';

        UPDATE  edw_preprod.lloyds.TBL_CLAIM_LLYDS_REPORT
        SET     lead_syndicate_no = '2232' ,
                lead_syndicate_name = 'LLOYD''S SYNDICATE 2232 AWH' ,
                awac_claim_line_no = 1
        WHERE   policysource IN ( 'GENIUS', 'TIRS' );
			
--flip genius currencies to iso
		with ccy as (
select 
currencycode,
isocode 
from 
edw_preprod.dbo.LOOKUP_ISO_CURRENCYRATES 
where ExchangeRateDate='*CURRENT')

update a
set
a.TIRSROECurrCodeReserve=tr.isocode,
a.TIRSROECurrCodeOrig=tor.isocode,
a.TIRSROECurrCodeSett=ts.isocode,
a.OrigCurrCode=o.isocode,
a.SettCurrCode=s.isocode,
a.ReserveCurrCode=r.isocode
from edw_preprod.lloyds.TBL_CLAIM_LLYDS_REPORT a
inner join ccy tr on a.TIRSROECurrCodeReserve=tr.currencycode
inner join ccy tor on a.TIRSROECurrCodeOrig=tor.currencycode
inner join ccy ts on a.TIRSROECurrCodeSett=ts.currencycode
inner join ccy o on a.OrigCurrCode=o.currencycode
inner join ccy s on a.SettCurrCode=s.currencycode
inner join ccy r on a.ReserveCurrCode=r.currencycode
where 
a.PolicyNumber like '%/%' --genius only
;

		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading EDW_PREPROD.LLOYDS.TBL_CLAIM_LLYDS_REPORT between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	





-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TBL_Claim_Llyds_Update


CREATE PROCEDURE [SSIS].[usp_LLYDS_TBL_Claim_Llyds_Update]
AS /**********************************************************************************************************
**     Name:    usp_LLYDS_TBL_Claim_Llyds_Update
**     Desc:    Update Consolidated table EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS 
**     Tables:  
** 			EDW_PREPROD.dbo.TBL_CLAIM_LLYDS
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		07/26/2011	Emil Pinkhasov  Initial Version 
**      07/26/2011	Emil Pinkhasov  Update table TBL_CLAIM_LLYDS and create table TBL_Claim_Llyds
**		07/27/2011	Jeff Devine		Cleaned up and put in Proc Template
**      08/17/2011  Rohit Motiani	Removed Update: USD amount=Settlement amount WHERE Settlement Currency=USD
									based on meeting with Matthew, Gideon and Vikram. Added changes per new template
**      08/17/2011  Rohit Motiani	Removed insert to TBL_CLAIM_LLYDS. Created a seperate proc for this
**      08/19/2011  Rohit Motiani	Added comments per code review. Removed CAST and CONVERT when inserting from #TEMP
**      10/10/2011  Rohit Motiani	Modified Assumed update code to include settlement measures
**      10/10/2011  Rohit Motiani	Modified Loss Description so as to reflect Cat Description
**      10/10/2011  Rohit Motiani	Added code to update unknown settlement measures and currency to USD
**		09/28/2012	Simon Assender	Added to the "claim hacks" section for September 2012 month end issues				
**		04/10/2012	Simon Assender	Removed manual hacks due to Creation script being altered to eliminate the need for them. With Paul Creedon	
**		08/19/2014	Kevin Broderick	Refactored accounting period details update statement to use ap details from Insight claim txns.												
**		08/20/2014	Kevin Broderick	Updated to consider historic records for accounting period update wrt to change above.	
**		12/20/2024  Subodh K		SD-319618 Updated DateOfLoss code block  to fix Blank DOL - Instead of just dtLossFrom,dtClaimMadeFrom which may be null at times
									it will now use dtClaim1stReported ,if those 2 are NULL
**		01/28/2025	CDA				SD-320690 - Revert change of SD-319618; caused duplicate trx w/ intro of additional date
*********************************************************************************************************/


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



			/* Manual claim hacks */
			-- Removed in version dated 04/10/2012

			/* End of manual claim hacks */
			
			/**************************************************
			Update Direct OpenBox Claims
			***************************************************/

        UPDATE  TBL_CLAIM
        SET     ClaimMovementDate = CM.dtMovementDate ,
                EventCode = TypeOfEvent.sEventCode ,
                SeverityCode = TypeOfServerity.sServerityCode ,
                ReserveROESett = CM.dReserveROESett ,
                SettROE = CM.dReserveROESett ,
                ReserveROEOrig = CM.dReserveROEOrig ,
                --PaidROEOrig = CM.dPaidROEOrig ,
                PaidROEOrig = CM.dReserveROEOrig ,
                SettCurrCode = CAST(c2.SCCY AS VARCHAR(10)) , --paid settelment currency
                OrigCurrCode = CAST(c1.SCCY AS VARCHAR(10)) ,  -- paid original currency
                ReserveCurrCode = CAST(c1.SCCY AS VARCHAR(10)) ,  -- reserve original currency
                TIRSCurrencyCodeSett = CAST(c2.SCCY AS VARCHAR(10)) ,
                TIRSCurrencyCodeOrig = CAST(c1.SCCY AS VARCHAR(10)) ,
                TIRSCurrencyCodeReserve = CAST(c1.SCCY AS VARCHAR(10)) ,
                ClaimMovementTypeCode = CASE cm.lPaymentTypeKey
                                          WHEN '20' THEN 'IND' -- PAYMENT
                                          WHEN '16' THEN 'SAL' -- SALVAGE RECOVERY
                                          WHEN '17' THEN 'SUB' -- SUBROGATION RECOVERY
                                          WHEN '15' THEN 'ALA' -- RECOVERY
                                          WHEN '10' THEN 'IND' -- RESERVE AMENDMENT ONLY
                                          WHEN '18' THEN 'IND' -- INITIAL RESERVE	                
                                        END ,
                PaymentTypeCode = CASE cm.lTransactionTypeKey
                                    WHEN 15 THEN 'Indemnity'
                                    WHEN 16 THEN 'Fee'
                                  END
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM -- Get claim movement key 
                ON CM.lClaimMovementKey = TBL_CLAIM.lClaimMovementKey
                JOIN SRC_LLOYDS_DB.dbo.Claim C -- Get claim key
                ON C.lClaimKey = CM.lClaimKey
                LEFT JOIN src_lloyds_db.dbo.TypeOfEvent TypeOfEvent -- Get event key
                ON TypeOfEvent.lEventKey = CM.lEventKey
                LEFT JOIN src_lloyds_db.dbo.TypeOfServerityCode TypeOfServerity -- Get Serverity Type
                ON TypeOfServerity.lTypeOfServerityCodeKey = C.lTypeOfServerityCodeKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c2 ON c2.LCURRENCYKEY = cm.lSettCcyKey									-- Get paid settelment currency
                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c1 ON c1.LCURRENCYKEY = cm.lReserveCcyOrigKey							-- Get reserve original currency
        WHERE   1 = 1															-- Only 'OPENBOX' and 'Direct' Claims
                AND TBL_CLAIM.BusinessType = 'Direct'
                AND TBL_CLAIM.PolicySource = 'OPENBOX'

			/**************************************************
			Update Incurred measures for Direct OpenBox Claims
			***************************************************/

        UPDATE  TBL_CLAIM
        SET     TotalIncurredSettlement = TotalOutstandingSettlement
                + TotalPaidSettlement ,
                TotalIncurredOriginal = TotalOutstandingOriginal
                + TotalPaidOriginal ,
                TotalIncurredUSD = TotalOutstandingUSD + TotalPaidUSD
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
        WHERE   1 = 1															-- Only 'OPENBOX' and 'Direct' Claims
                AND TBL_CLAIM.BusinessType = 'Direct'
                AND TBL_CLAIM.PolicySource = 'OPENBOX'

			/**************************************************
			Update for Ceded Direct OpenBox Claims
			***************************************************/
        UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
        SET     TotalOutstandingSettlementCeded = TotalOutstandingSettlement ,
                TotalOutstandingOriginalCeded = TotalOutstandingOriginal ,
                TotalOutstandingUSDCeded = TotalOutstandingUSD ,
                TotalPaidSettlementCeded = TotalPaidSettlement ,
                TotalPaidOriginalCeded = TotalPaidOriginal ,
                TotalPaidUSDCeded = TotalPaidUSD ,
                TotalIncurredSettlementCeded = TotalIncurredSettlement ,
                TotalIncurredOriginalCeded = TotalIncurredOriginal ,
                TotalIncurredUSDCeded = TotalIncurredUSD ,
                RIOverrideCeded = RIOverride ,
                AuthNetLossAndALAEPaidCeded = AuthNetLossAndALAEPaid ,
                LAECeded = LAE ,
                TotalOutstandingSettlement = 0 ,
                TotalOutstandingOriginal = 0 ,
                TotalOutstandingUSD = 0 ,
                TotalPaidSettlement = 0 ,
                TotalPaidOriginal = 0 ,
                TotalPaidUSD = 0 ,
                TotalIncurredSettlement = 0 ,
                TotalIncurredOriginal = 0 ,
                TotalIncurredUSD = 0 ,
                RIOverride = 0 ,
                AuthNetLossAndALAEPaid = 0 ,
                LAE = 0
        WHERE   1 = 1														-- Only 'OPENBOX' and 'Direct' Claims
                AND BusinessType = 'Direct'
                AND PolicySource = 'OPENBOX'
                AND isRI = 1
					
			/**************************************************
			Update for Assumed OpenBox Claims
			***************************************************/
			
        UPDATE  TBL_CLAIM
        SET     ClaimMovementDate = CM.dtMovementDate ,
                EventCode = TypeOfEvent.sEventCode ,
                SeverityCode = TypeOfServerity.sServerityCode ,
                ReserveROESett = CM.dReserveROESett ,
                SettROE = CM.dReserveROESett ,
                ReserveROEOrig = CM.dReserveROEOrig ,
                --PaidROEOrig = CM.dPaidROEOrig ,
                PaidROEOrig = CM.dReserveROEOrig ,
                SettCurrCode = CAST(c2.SCCY AS VARCHAR(10)) ,
                OrigCurrCode = CAST(c1.SCCY AS VARCHAR(10)) ,  -- paid original currency
                ReserveCurrCode = CAST(c1.SCCY AS VARCHAR(10)) ,
                TIRSCurrencyCodeSett = CAST(c2.SCCY AS VARCHAR(10)) ,
                TIRSCurrencyCodeOrig = CAST(c1.SCCY AS VARCHAR(10)) ,
                TIRSCurrencyCodeReserve = CAST(c1.SCCY AS VARCHAR(10)) ,
                ClaimMovementTypeCode = CASE cm.lPaymentTypeKey
                                          WHEN '20' THEN 'IND' -- PAYMENT
                                          WHEN '16' THEN 'SAL' -- SALVAGE RECOVERY
                                          WHEN '17' THEN 'SUB' -- SUBROGATION RECOVERY
                                          WHEN '15' THEN 'ALA' -- RECOVERY
                                          WHEN '10' THEN 'IND' -- RESERVE AMENDMENT ONLY
                                          WHEN '18' THEN 'IND' -- INITIAL RESERVE	                
                                        END ,
                TotalOutstandingSettlement = dTotalReserveMovementSettShare ,
                TotalPaidSettlement = dPaidThisTimeSettShare ,
                TotalIncurredSettlement = dTotalReserveMovementSettShare
                + dPaidThisTimeSettShare
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM -- Get claim movement key 
                ON CM.lClaimMovementKey = TBL_CLAIM.lClaimMovementKey
                JOIN SRC_LLOYDS_DB.dbo.Claim C -- Get claim key
                ON C.lClaimKey = CM.lClaimKey
                LEFT JOIN src_lloyds_db.dbo.TypeOfEvent TypeOfEvent -- Get event key
                ON TypeOfEvent.lEventKey = CM.lEventKey
                LEFT JOIN src_lloyds_db.dbo.TypeOfServerityCode TypeOfServerity -- Get Serverity Type
                ON TypeOfServerity.lTypeOfServerityCodeKey = C.lTypeOfServerityCodeKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c2 ON c2.LCURRENCYKEY = cm.lSettCcyKey-- Get paid settelment currency
                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c1 ON c1.LCURRENCYKEY = cm.lReserveCcyOrigKey-- Get reserve original currency
        WHERE   1 = 1																	-- Only 'OPENBOX' and 'Assumed' Claims
                AND TBL_CLAIM.BusinessType = 'Assumed'
                AND TBL_CLAIM.PolicySource = 'OPENBOX'

			/**************************************************
			Update LatestMovementflag for OpenBox Claims
			***************************************************/
        UPDATE  TBL_CLAIM
        SET     LatestMovementFlag = 0
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
        WHERE   1 = 1																	-- Only 'OPENBOX' Claims
                AND TBL_CLAIM.PolicySource = 'OPENBOX'
			

			/**************************************************
			Update LossDescription for OpenBox Claims
			***************************************************/
			
        UPDATE  TBL_CLAIM
        SET     LossDescription = TOC.sCatastrophe
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM ON TBL_CLAIM.lClaimMovementKey = CM.lClaimMovementKey
                JOIN SRC_LLOYDS_DB.dbo.Claim C ON C.lClaimKey = CM.lClaimKey
                JOIN SRC_LLOYDS_DB.dbo.TypeOfCAT TOC ON C.lCatCodeKey = TOC.lCatCodeKey

			/***************************************************
			Both direct AND assumed, but only indemnity
			****************************************************/
			
        UPDATE  TBL_CLAIM
        SET     TBACode = trq.sCode
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM -- Get claim movement key 
                ON CM.lClaimMovementKey = TBL_CLAIM.lClaimMovementKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfReserveQualifier trq -- Get Type Of Reserve Qualifier
                ON trq.lTypeOfReserveQualifierKey = CM.lTypeOfReserveQualifierKey
        WHERE   1 = 1
                AND TBL_CLAIM.PolicySource = 'OPENBOX'
                AND TBL_CLAIM.PaymentTypeCode = 'Indemnity'						

--smjh 31Jan2012
---------------------------------------------------------------------------
	Update     EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
	Set DateOfLoss =case when isnull(C.dtLossFrom,0)=0 THEN CONVERT(VARCHAR(10), C.dtClaimMadeFrom,101) ELSE CONVERT(VARCHAR(10), C.dtLossFrom,101) END --CDA
	--SET DateOfLoss = CONVERT(VARCHAR(10),COALESCE(C.dtLossFrom,C.dtClaimMadeFrom,c.dtClaim1stReported),101)  --SD-319618 using dtClaim1stReported if other 2 are NULL
	FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS 
                JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM ON EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS.lClaimMovementKey = CM.lClaimMovementKey
                JOIN SRC_LLOYDS_DB.dbo.Claim C ON C.lClaimKey = CM.lClaimKey
-------------------------------------------------------------------------------


			/***************************************************************
			TIRS Claims Processed (External) = 'N'
			Start:  TIRS external calculation to MAX per RegistratedDate 
			****************************************************************/

      
		                      

			/**************************************************************
			End:  TIRS external calculation to MAX per AccountedToDate
			***************************************************************/

			/*************************************
			TIRS external 'N'
			**************************************/
			
        UPDATE  TBL_CLAIM
        SET     TIRSAccountedToDate = SUBSTRING(CONVERT(VARCHAR, TIRSRegistratedDate, 101),
                                                7, 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR, TIRSRegistratedDate, 101), 1, 2)
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
        WHERE   1 = 1																-- Only 'TIRS' and 'Assumed' Claims
                AND TBL_CLAIM.PolicySource = 'TIRS'
                AND ClaimsProcessedFlag = 'N'


			/*************************************
			TIRS(reserve)
			**************************************/
			
        UPDATE  TBL_CLAIM
        SET     TIRSCurrencyCodeSett = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                TIRSCurrencyCodeOrig = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                TIRSCurrencyCodeReserve = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                SettROE = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                    THEN 1
                                    ELSE 0
                               END AS NUMERIC(18, 7)) ,
                PaidROEOrig = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                        THEN 1
                                        ELSE 0
                                   END AS NUMERIC(18, 7)) ,
                ReserveROEOrig = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                           THEN 1
                                           ELSE 0
                                      END AS NUMERIC(18, 7)) ,
                ReserveROESett = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                           THEN 1
                                           ELSE 0
                                      END AS NUMERIC(18, 7))
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN EDW_PREPROD.dbo.map_contract_edw mc -- Get Policy Number
                ON CASE WHEN mc.CONTRACT_REFERENCE <> ''
                        THEN mc.CONTRACT_REFERENCE
                        ELSE mc.CONTRACT_NBR
                   END = TBL_CLAIM.PolicyNumber
                JOIN EDW_PREPROD.WHSUSR.RS_RI_Underwriting rs ON rs.CNTRCT_SEC_OID = mc.BE_ID
                JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR oc -- Get Original Curr
                ON oc.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE --  Get Orig ROE
                ON TIRS_ROE.TIRS_CURRENCY_CODE = oc.TIRS_ORIG_CURR_CD
        WHERE   1 = 1
                AND TBL_CLAIM.BusinessType = 'Assumed'
                AND TBL_CLAIM.PolicySource = 'TIRS'
                AND TBL_CLAIM.SettROE = 0
                AND TBL_CLAIM.PaidROEOrig = 0
                AND TBL_CLAIM.ReserveROEOrig = 0
                AND TBL_CLAIM.ReserveROESett = 0
                AND mc.START_DATE <= GETDATE()
                AND mc.END_DATE > GETDATE()
                AND TIRS_ROE.LATEST_RATES_FLG = 'Y'
				AND ClaimsProcessedFlag = 'Y'
			  
      UPDATE  TBL_CLAIM
        SET     
        --SELECT 
				TIRSCurrencyCodeSett = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                TIRSCurrencyCodeOrig = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                TIRSCurrencyCodeReserve = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                SettROE = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                    THEN 1
                                    ELSE 0
                               END AS NUMERIC(18, 7)) ,
                PaidROEOrig = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                        THEN 1
                                        ELSE 0
                                   END AS NUMERIC(18, 7)) ,
                ReserveROEOrig = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                           THEN 1
                                           ELSE 0
                                      END AS NUMERIC(18, 7)) ,
                ReserveROESett = CAST(CASE WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                           THEN 1
                                           ELSE 0
                                      END AS NUMERIC(18, 7))
        FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                JOIN EDW_PREPROD.dbo.map_contract_edw mc -- Get Policy Number
                ON CASE WHEN mc.CONTRACT_REFERENCE <> ''
                        THEN mc.CONTRACT_REFERENCE
                        ELSE mc.CONTRACT_NBR
                   END = TBL_CLAIM.PolicyNumber
                JOIN EDW_PREPROD.WHSUSR.RS_RI_Underwriting rs ON rs.CNTRCT_SEC_OID = mc.BE_ID
                --JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR oc -- Get Original Curr
                --ON oc.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE --  Get Orig ROE
                ON TIRS_ROE.TIRS_CURRENCY_CODE = TBL_CLAIM.tirscurrencycodeorig
        WHERE   1 = 1
                AND TBL_CLAIM.BusinessType = 'Assumed'
                AND TBL_CLAIM.PolicySource = 'TIRS'
                AND TBL_CLAIM.SettROE = 0
                AND TBL_CLAIM.PaidROEOrig = 0
                AND TBL_CLAIM.ReserveROEOrig = 0
                AND TBL_CLAIM.ReserveROESett = 0
                AND mc.START_DATE <= GETDATE()
                AND mc.END_DATE > GETDATE()
                AND TIRS_ROE.LATEST_RATES_FLG = 'Y'			  
			    AND mc.CONTRACT_NBR <> '133092011'
			     
			     
                  UPDATE    TBL_CLAIM
                  SET       TIRSCurrencyCodeSett = CAST(r.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                            TIRSCurrencyCodeOrig = CAST(r.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                            TIRSCurrencyCodeReserve = CAST(r.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                            SettCurrCode = CAST(r.K1CURRENCY_CODE AS VARCHAR(10)) ,
                            OrigCurrCode = CAST(r.K1CURRENCY_CODE AS VARCHAR(10)) ,
                            ReserveCurrCode = CAST(r.K1CURRENCY_CODE AS VARCHAR(10)) ,
                            SettROE = r.exchange_rate ,
                            PaidROEOrig = r.exchange_rate ,
                            ReserveROEOrig = r.exchange_rate ,
                            ReserveROESett = r.exchange_rate 
                  FROM      EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                            INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE r 
								ON r.TIRS_CURRENCY_CODE = TBL_CLAIM.tirscurrencycodeorig
                  WHERE     1 = 1
                            AND TBL_CLAIM.BusinessType = 'Assumed'
                            AND TBL_CLAIM.PolicySource = 'TIRS'
                            AND PolicyNumber = '133092011'
                            AND r.LATEST_RATES_FLG = 'Y'
                            AND TBL_CLAIM.SettROE = 0
                            AND TBL_CLAIM.PaidROEOrig = 0
                            AND TBL_CLAIM.ReserveROEOrig = 0
                            AND TBL_CLAIM.ReserveROESett = 0
			  
        UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
        SET     TotalOutstandingSettlement = ISNULL(TotalOutstandingSettlement,
                                                    0) ,
                TotalOutstandingOriginal = ISNULL(TotalOutstandingOriginal, 0) ,
                TotalOutstandingUSD = ISNULL(TotalOutstandingUSD, 0) ,
                TotalPaidSettlement = ISNULL(TotalPaidSettlement, 0) ,
                TotalPaidOriginal = ISNULL(TotalPaidOriginal, 0) ,
                TotalPaidUSD = ISNULL(TotalPaidUSD, 0) ,
                TotalIncurredSettlement = ISNULL(TotalIncurredSettlement, 0) ,
                TotalIncurredOriginal = ISNULL(TotalIncurredOriginal, 0) ,
                TotalIncurredUSD = ISNULL(TotalIncurredUSD, 0) ,
                SettROE = ISNULL(SettROE, 0) ,
                PaidROEOrig = ISNULL(PaidROEOrig, 0) ,
                ReserveROEOrig = ISNULL(ReserveROEOrig, 0) ,
                ReserveROESett = ISNULL(ReserveROESett, 0) ,
                TotalOutstandingSettlementCeded = ISNULL(TotalOutstandingSettlementCeded,
                                                         0) ,
                TotalOutstandingOriginalCeded = ISNULL(TotalOutstandingOriginalCeded,
                                                       0) ,
                TotalOutstandingUSDCeded = ISNULL(TotalOutstandingUSDCeded, 0) ,
                TotalPaidSettlementCeded = ISNULL(TotalPaidSettlementCeded, 0) ,
                TotalPaidOriginalCeded = ISNULL(TotalPaidOriginalCeded, 0) ,
                TotalPaidUSDCeded = ISNULL(TotalPaidUSDCeded, 0) ,
                TotalIncurredSettlementCeded = ISNULL(TotalIncurredSettlementCeded,
                                                      0) ,
                TotalIncurredOriginalCeded = ISNULL(TotalIncurredOriginalCeded,
                                                    0) ,
                TotalIncurredUSDCeded = ISNULL(TotalIncurredUSDCeded, 0) ,
                RIOverrideCeded = ISNULL(RIOverrideCeded, 0) ,
                AuthNetLossAndALAEPaidCeded = ISNULL(AuthNetLossAndALAEPaidCeded,
                                                     0) ,
                LAECeded = ISNULL(LAECeded, 0) ;
			
			/***************************************
			Define CTE for Gross written Premium USD
			***************************************/
			
        WITH    CTE_LOOKUP_LLOYDS_OPENBOX
                  AS ( SELECT   PolicyNumber ,
                                SUM(Written_Premium_USD_Reporting) AS Written_Premium_USD_Reporting
                       FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                       GROUP BY PolicyNumber
                     )
            /*************************************************
			Update from EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
			**************************************************/	
				
				UPDATE  TBL_CLAIM
                SET     T2Code = LOOKUP_LLOYDS_OPENBOX.T2Code ,
                        T9Code = LOOKUP_LLOYDS_OPENBOX.T9Code ,
                        LOB = CAST(LOOKUP_LLOYDS_OPENBOX.Class AS VARCHAR(50)) ,
                        RCC = LOOKUP_LLOYDS_OPENBOX.RiskCode ,
                        YOA = LOOKUP_LLOYDS_OPENBOX.YOA ,
                        COB = LOOKUP_LLOYDS_OPENBOX.COB ,
                        Broker = CAST(LOOKUP_LLOYDS_OPENBOX.BrokerCompany AS VARCHAR(30)) ,
                        Assured = CAST(LOOKUP_LLOYDS_OPENBOX.AssuredCompany AS VARCHAR(30)) ,
                        SignedLinePercent = LOOKUP_LLOYDS_OPENBOX.SignedLinePercent ,
                        GrossWrittenPremiumUSDReporting = CTE.Written_Premium_USD_Reporting
                FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS TBL_CLAIM
                        JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LOOKUP_LLOYDS_OPENBOX ON LOOKUP_LLOYDS_OPENBOX.PolicyNumber = TBL_CLAIM.PolicyNumber
                        JOIN CTE_LOOKUP_LLOYDS_OPENBOX CTE -- Get Gross Written Premium USD
                        ON CTE.PolicyNumber = TBL_CLAIM.PolicyNumber

			/***************************************************
			Update unknown Settlement measures to USD amounts
			***************************************************/
        UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
        SET     TotalPaidSettlement = Totalpaidusd ,
                TIRSCurrencyCodeSett = 'USD' ,
                TotalIncurredSettlement = TotalIncurredUSD
        WHERE   Totalpaidusd <> 0
                AND TIRSCurrencyCodeSett = '-9999'


        UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
        SET     TotalPaidSettlement = Totalpaidusd ,
                TIRSCurrencyCodeSett = 'USD' ,
                TotalIncurredSettlement = TotalIncurredUSD
        WHERE   Totalpaidusd <> 0
                AND TotalPaidsettlement = 0 
			
--update claim handler for ob until reg edw mapping is corrected)
UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
 set claim_handler=upper(cn.sNotes)
 from 
 EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS tcl inner join src_lloyds_db.dbo.claim c on c.sclaimreference=tcl.claimsreference COLLATE SQL_Latin1_General_CP1_CI_AS inner join
 src_lloyds_db.dbo.ClaimNotes cn on cn.lClaimKey=c.lclaimkey inner join src_lloyds_db.dbo.typeofclaimnote tc on cn.lTypeOfNoteKey=tc.lTypeOfClaimNoteKey
 where tc.sCode='CH' and tcl.policysource='OPENBOX' 
 
--update status for openbox assumed
 UPDATE  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
set claim_status=cbl.sBureauStatus
from 
EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS tcl 
inner join SRC_LLOYDS_DB.dbo.Claim clm
on clm.sClaimReference = tcl.claimsreference COLLATE SQL_Latin1_General_CP1_CI_AS
inner join SRC_LLOYDS_DB.dbo.ClaimBureauLloyds cbl 
on clm.lClaimKey = cbl.lclaimkey
where 
tcl.policysource='OPENBOX' 
			

			

UPDATE  insight.mapping.claim_transactions
SET     movement_date = '2014-04-01' ,
        insert_datetime = '2014-04-01'
WHERE   external_key IN ( 8078, 8085, 8086, 8077 )

UPDATE  insight.mapping.claim_transactions
SET     insert_datetime = '2014-04-01'
WHERE   external_key IN (
        SELECT  lClaimMovementKey
        FROM    aw_src.openbox_insight.ClaimMovement cl
        WHERE   lClaimKey IN (
                SELECT  lClaimKey
                FROM    SRC_LLOYDS_DB.dbo.Claim
                WHERE   sClaimReference IN ( '40218670314', '40246581013',
                                             '40246581013', '40345540314',
                                             '40150621112' ) )
                AND dtMovementDate = '2014-03-27' )

-- KB 20140819									 
UPDATE  c
SET     accounting_period_key = x.accounting_period_key ,
        accounting_period_date = x.accounting_period_start_date ,
        insert_datetime = x.insert_datetime
FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS c
        INNER JOIN ( SELECT 
							external_key ,
							insert_datetime ,    
							CASE 
								WHEN ap1.accounting_period_key < 160
									THEN ap1.accounting_period_key
								ELSE ap2.accounting_period_key
							END accounting_period_key,
							CASE 
								WHEN ap1.accounting_period_key < 160
									THEN ap1.accounting_period_start_date
								ELSE ap2.accounting_period_start_date
							END accounting_period_start_date
					FROM   ( SELECT    RANK() OVER ( PARTITION BY external_key ORDER BY insert_datetime ASC ) AS rnk ,
										external_key ,
										insert_datetime ,
										movement_date ,
										accounting_period_key
							  FROM      insight.mapping.claim_transactions ct
							) AS a
							CROSS APPLY aw_stg.dbo.get_transaction_date(a.insert_datetime, '2010-01-01') d
							INNER JOIN Insight.dbo.accounting_periods ap1 ON d.accounting_period_key = ap1.accounting_period_key
							INNER JOIN Insight.dbo.accounting_periods ap2 ON a.accounting_period_key = ap2.accounting_period_key
					WHERE  rnk = 1
                   ) x ON x.external_key = c.lClaimMovementKey

UPDATE  t
SET     accounting_Period_date = '2014-05-01'
FROM    EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS t
WHERE   businesstype = 'Assumed'
        AND PolicySource = 'Openbox'
        AND accounting_Period_date IS NULL


			/* Logic Complete */
						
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
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading EDW_PREPROD.LLOYDS.TBL_CLAIM_LLYDS between '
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

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


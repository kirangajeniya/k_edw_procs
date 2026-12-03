-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_policy_debt_update


CREATE PROCEDURE ssis.usp_llyds_lookup_lloyds_policy_debt_update
AS

    SET NOCOUNT ON
    
	
	DECLARE @vdt_current_Date AS DATETIME = GETDATE()
	DECLARE @dt AS DATE = '2012-08-01'
	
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
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			



			/****************************************************************************************
			Per recent discussion with Mike, Premium should be allocated before Additional Premium 
			for positive Amounts. Negative amounts should be allocated first starting with the lowest
			*****************************************************************************************/
			UPDATE  PolicyDebt
			SET     PolicyDebt.AllocationSeq = CAST(( CAST(PolicyDebtPremiumMax.PMAllocationSeq AS VARCHAR)
													  + '.'
													  + CAST(( CAST(PolicyDebt.AllocationSeq AS INT) ) AS VARCHAR) ) AS DECIMAL(7,
																		  4))
			FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PolicyDebt
					JOIN ( SELECT   lOriginalPolicySectionKey ,
									lLiabilityPremiumCcyKey ,
									DueDate ,
									CAST(MAX(AllocationSeq) AS INT) AS PMAllocationSeq
						   FROM     EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
						   WHERE    PremiumBasis IN ( 'PM' )---Premium basis='Premium'
						   GROUP BY lOriginalPolicySectionKey ,
									lLiabilityPremiumCcyKey ,
									DueDate
						 ) PolicyDebtPremiumMax ON PolicyDebt.lOriginalPolicySectionKey = PolicyDebtPremiumMax.lOriginalPolicySectionKey--on Original Section Key
												   AND PolicyDebt.lLiabilityPremiumCcyKey = PolicyDebtPremiumMax.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
												   AND PolicyDebt.DueDate = PolicyDebtPremiumMax.DueDate--on Due Date
												   AND EXISTS ( SELECT  1
																FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PolicyDebtInner
																WHERE   PolicyDebt.lOriginalPolicySectionKey = PolicyDebtInner.lOriginalPolicySectionKey--on Original Section Key
																		AND PolicyDebt.lLiabilityPremiumCcyKey = PolicyDebtInner.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																		AND PolicyDebt.DueDate = PolicyDebtPremiumMax.DueDate--on Due Date
																		AND PolicyDebtInner.PremiumBasis IN (
																		'PM' )---Premium basis='Premium'
																		AND PolicyDebtInner.AllocationSeq > PolicyDebt.AllocationSeq--check to see if there are any premium allocations that have a greater Premium allocation sequence
																		AND PolicyDebt.Gross_PremiumOCOurShareSigned < PolicyDebtInner.Gross_PremiumOCOurShareSigned---check on the premium amount
																		AND PolicyDebtInner.Gross_PremiumOCOurShareSigned > 0 --gross premium higher than 0
			)
			WHERE   1 = 1
				AND PremiumBasis = 'AP' --Additional Premium
				AND PolicyDebt.Gross_PremiumOCOurShareSigned > 0 --gross premium higher than 0

			UPDATE  EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			SET     AllocationSeq = LPolicyLiabilityCustomInstalmentKEY-260700
			FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			WHERE   1 = 1
				AND SectionReference = 'P04172F24AA'
				AND PremiumCCY = 'USD'
				AND Gross_PremiumOCOurShareSigned > 0

			/*************************************************
			Get Cash from PolicySigningCash. 
			Include on lTypeOfTransaction <=3 (Only Premiums) Per Jody
			**************************************************/

			UPDATE  PD
			SET     GrossCashOriginal = CA.GrossCashOriginal ,
					GrossCashUSD = CA.GrossCashUSD ,
					NetCashOriginal = CA.NetCashOriginal ,
					NetCashUSD = CA.NetCashUSD
			FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
					JOIN ( SELECT   lOriginalPolicySectionKey ,
									lOriginalCurrencyKey AS lLiabilityPremiumCcyKey	,
									SUM(dAmountGrossOrig) AS GrossCashOriginal ,
									SUM(dAmountNetOrig) AS NetCashOriginal ,
									SUM(dAmountGrossUSD) AS GrossCashUSD ,
									SUM(dAmountNetUSD) AS NetCashUSD
						   FROM     SRC_LLOYDS_DB.dbo.PolicySigningCash
						   WHERE    isnull(dtActualPaymentDate,dtSigningDate) <= @vdt_current_Date--get Cash where the actual payment date is not in the future
									AND lTypeOfTransactionKey <= 3---Only include Premiums. Exclude claims and RI signings
						   GROUP BY lOriginalPolicySectionKey ,
									lOriginalCurrencyKey--,dSectionPremiumROE
			               
						 ) CA 
						ON PD.lOriginalPolicySectionKey = CA.lOriginalPolicySectionKey--on Original Section Key
						AND PD.lLiabilityPremiumCcyKey = CA.lLiabilityPremiumCcyKey--on Liability Premium Currency Key


			/*******************************************
			Find Cumm figures based on AllocationSeq
			*******************************************/
			UPDATE  PD
			SET     GrossPremiumOCOurShareSignedCummOriginal = ( SELECT SUM(Gross_PremiumOCOurShareSigned)--cummulative sum of all gross original premiums
																 FROM   EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
																 WHERE  PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																		AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																		AND PDINN.AllocationSeq <= PD.AllocationSeq
															   ) ,--sum of all allocations within this allocation sequence
					NetPremiumOCOurShareSignedCummOriginal = ( SELECT   SUM(Net_PremiumOCOurShareSigned) --cummulative sum of all net original premiums
															   FROM     EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
															   WHERE    PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																		AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																		AND PDINN.AllocationSeq <= PD.AllocationSeq
															 ) ,--sum of all allocations within this allocation sequence
					GrossPremiumOCOurShareSignedCummUSD = ( SELECT  SUM(GrossPremiumUSDOurShare_Signed)--cummulative sum of all gross USD premiums
															FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
															WHERE   PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																	AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																	AND PDINN.AllocationSeq <= PD.AllocationSeq
														  ) ,--sum of all allocations within this allocation sequence
					NetPremiumOCOurShareSignedCummUSD = ( SELECT    SUM(NetPremiumUSDOurShareSigned)--cummulative sum of all net USD premiums
														  FROM      EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
														  WHERE     PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																	AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																	AND PDINN.AllocationSeq <= PD.AllocationSeq
														)--sum of all allocations within this allocation sequence
			FROM    
				EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD


			/********************************************
			Get difference between cummulative and cash
			********************************************/
			UPDATE  EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			SET     GrossPremiumOCOurShareSignedCummOriginalDiff = GrossCashOriginal
					- GrossPremiumOCOurShareSignedCummOriginal--Gross Cash Orig-Gross Cummulative Cash Original
					,
					GrossPremiumOCOurShareSignedCummUSDDiff = GrossCashUSD
					- GrossPremiumOCOurShareSignedCummUSD--Gross Cash USD-Gross Cummulative Cash USD
					,
					NetPremiumOCOurShareSignedCummOriginalDiff = NetCashOriginal
					- NetPremiumOCOurShareSignedCummOriginal--Net Cash Orig-Net Cummulative Cash Original
					,
					NetPremiumOCOurShareSignedCummUSDDiff = NetCashUSD
					- NetPremiumOCOurShareSignedCummUSD
			--Net Cash USD-Net Cummulative Cash USD


			/******************************************************
			Get Allocated Cash. This update encapsulates the
			distribution logic 
			*****************************************/

			UPDATE  PD
			SET     GrossAllocatedCashOriginal = ROUND(( CASE WHEN GrossPremiumOCOurShareSignedCummOriginalDiff >= 0
															  THEN Gross_PremiumOCOurShareSigned
															  WHEN GrossPremiumOCOurShareSignedCummOriginalDiff < 0
															  AND EXISTS (select 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
																			  WHERE     PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																				AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																				AND PDINN.AllocationSeq > PD.AllocationSeq
																				AND PDINN.GrossPremiumOCOurShareSignedCummOriginalDiff >= 0)
															  THEN Gross_PremiumOCOurShareSigned
															  WHEN GrossPremiumOCOurShareSignedCummOriginalDiff < 0
																   AND ( Gross_PremiumOCOurShareSigned
																		 + GrossPremiumOCOurShareSignedCummOriginalDiff ) >= 0
															  THEN ( Gross_PremiumOCOurShareSigned
																	 + GrossPremiumOCOurShareSignedCummOriginalDiff )
															  ELSE 0
														 END ), 2)--apportion Gross Premium Cumm Orig to all rows
					,
					GrossAllocatedCashUSD = ROUND(( CASE WHEN GrossPremiumOCOurShareSignedCummUSDDiff >= 0
														 THEN GrossPremiumUSDOurShare_Signed
													     WHEN GrossPremiumOCOurShareSignedCummUSDDiff < 0
														 AND EXISTS (select 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
																			  WHERE     PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																				AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																				AND PDINN.AllocationSeq > PD.AllocationSeq
																				AND PDINN.GrossPremiumOCOurShareSignedCummUSDDiff >= 0)
													     THEN GrossPremiumUSDOurShare_Signed
														 WHEN GrossPremiumOCOurShareSignedCummUSDDiff < 0
															  AND ( GrossPremiumUSDOurShare_Signed
																	+ GrossPremiumOCOurShareSignedCummUSDDiff ) >= 0
														 THEN ( GrossPremiumUSDOurShare_Signed
																+ GrossPremiumOCOurShareSignedCummUSDDiff )
														 ELSE 0
													END ), 2)--apportion Gross Premium Cumm USD to all rows
					,
					NetAllocatedCashOriginal = ROUND(( CASE WHEN NetPremiumOCOurShareSignedCummOriginalDiff >= 0
															THEN Net_PremiumOCOurShareSigned
															WHEN NetPremiumOCOurShareSignedCummOriginalDiff < 0
															AND EXISTS (select 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
																			  WHERE     PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																				AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																				AND PDINN.AllocationSeq > PD.AllocationSeq
																				AND PDINN.NetPremiumOCOurShareSignedCummOriginalDiff >= 0)
															THEN Net_PremiumOCOurShareSigned
															WHEN NetPremiumOCOurShareSignedCummOriginalDiff < 0
																 AND ( Net_PremiumOCOurShareSigned
																	   + NetPremiumOCOurShareSignedCummOriginalDiff ) >= 0
															THEN ( Net_PremiumOCOurShareSigned
																   + NetPremiumOCOurShareSignedCummOriginalDiff )
															ELSE 0
													   END ), 2)--apportion Net Premium Cumm Orig to all rows
					,
					NetAllocatedCashUSD = ROUND(( CASE WHEN NetPremiumOCOurShareSignedCummUSDDiff >= 0
													   THEN NetPremiumUSDOurShareSigned
   													   WHEN NetPremiumOCOurShareSignedCummUSDDiff < 0
															AND EXISTS (select 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
																			  WHERE     PDINN.lOriginalPolicySectionKey = PD.lOriginalPolicySectionKey--on Original Section Key
																				AND PDINN.lLiabilityPremiumCcyKey = PD.lLiabilityPremiumCcyKey--on Liability Premium Currency Key
																				AND PDINN.AllocationSeq > PD.AllocationSeq
																				AND PDINN.NetPremiumOCOurShareSignedCummUSDDiff >= 0)
															THEN NetPremiumUSDOurShareSigned
													   WHEN NetPremiumOCOurShareSignedCummUSDDiff < 0
															AND ( NetPremiumUSDOurShareSigned
																  + NetPremiumOCOurShareSignedCummUSDDiff ) >= 0
													   THEN ( NetPremiumUSDOurShareSigned
															  + NetPremiumOCOurShareSignedCummUSDDiff )
													   ELSE 0
												  END ), 2)
			FROM    
				EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
			--apportion Net Premium Cumm Orig to all rows


			/*******************************
			Get Outstanding Debt
			*******************************/

			UPDATE  EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			SET     GrossOutstandingDebtOriginal = ROUND(( Gross_PremiumOCOurShareSigned
														   - GrossAllocatedCashOriginal ),
														 2)--Gross premium Original-Gross Allocated Cash Original
					,
					GrossOutstandingDebtUSD = ROUND(( GrossPremiumUSDOurShare_Signed
													  - GrossAllocatedCashUSD ), 2)--Gross premium USD-Gross Allocated Cash USD
					,
					NetOutstandingDebtOriginal = ROUND(( Net_PremiumOCOurShareSigned
														 - NetAllocatedCashOriginal ), 2)--Net premium Original-Net Allocated Cash Original
					,
					NetOutstandingDebtUSD = ROUND(( NetPremiumUSDOurShareSigned
													- NetAllocatedCashUSD ), 2)
			--Net premium USD-Net Allocated Cash USD


			/**********************************
			Get unallocated cash
			**********************************/
			UPDATE  PD
			SET     GrossUnallocatedCashOriginal = ROUND(( CASE WHEN UNC.GrossPremiumOCOurShareSignedCummOriginalDiff > 0
																THEN UNC.GrossPremiumOCOurShareSignedCummOriginalDiff
																ELSE 0
														   END ), 2)--apportion unallocated gross cash original to all rows
					,
					GrossUnallocatedCashUSD = ROUND(( CASE WHEN UNC.GrossPremiumOCOurShareSignedCummUSDDiff > 0
														   THEN UNC.GrossPremiumOCOurShareSignedCummUSDDiff
														   ELSE 0
													  END ), 2)--apportion unallocated gross cash usd to all rows
					,
					NetUnallocatedCashOriginal = ROUND(( CASE WHEN UNC.NetPremiumOCOurShareSignedCummOriginalDiff > 0
															  THEN UNC.NetPremiumOCOurShareSignedCummOriginalDiff
															  ELSE 0
														 END ), 2)--apportion unallocated net cash original to all rows
					,
					NetUnallocatedCashUSD = ROUND(( CASE WHEN UNC.NetPremiumOCOurShareSignedCummUSDDiff > 0
														 THEN UNC.NetPremiumOCOurShareSignedCummUSDDiff
														 ELSE 0
													END ), 2)--apportion unallocated net cash usd to all rows
			FROM    EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
					JOIN ( SELECT   PD.LPolicyLiabilityCustomInstalmentKEY ,
									PD.GrossPremiumOCOurShareSignedCummOriginalDiff ,
									PD.GrossPremiumOCOurShareSignedCummUSDDiff ,
									PD.NetPremiumOCOurShareSignedCummOriginalDiff ,
									PD.NetPremiumOCOurShareSignedCummUSDDiff
						   FROM     EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
									JOIN ( SELECT   lOriginalPolicySectionKey ,
													lLiabilityPremiumCcyKey ,
													MAX(AllocationSeq) AS AllocationSeq
										   FROM     EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
										   GROUP BY lOriginalPolicySectionKey ,
													lLiabilityPremiumCcyKey
										 ) MAXALLOC --Get the maximum allocation for a section and liability premium currency 
									ON PD.lOriginalPolicySectionKey = MAXALLOC.lOriginalPolicySectionKey--on Original Section Key
									   AND PD.lLiabilityPremiumCcyKey = MAXALLOC.lLiabilityPremiumCcyKey--on liability currency key
									   AND PD.AllocationSeq = MAXALLOC.AllocationSeq--on allocation sequence
						   WHERE    PD.GrossPremiumOCOurShareSignedCummOriginalDiff > 0
									OR GrossPremiumOCOurShareSignedCummUSDDiff > 0
									OR NetPremiumOCOurShareSignedCummOriginalDiff > 0
									OR NetPremiumOCOurShareSignedCummUSDDiff > 0---allocation logic
			               
						 ) UNC ON PD.LPolicyLiabilityCustomInstalmentKEY = UNC.LPolicyLiabilityCustomInstalmentKEY
			---on liability custom instalment key


			/**********************************************
			UPDATE Policy Debt lookup table from the 
			staging table
			***********************************************/

			UPDATE  LKP
			SET     GrossAllocatedCashOriginal = STG.GrossAllocatedCashOriginal ,
					GrossAllocatedCashUSD = STG.GrossAllocatedCashUSD ,
					NetAllocatedCashOriginal = STG.NetAllocatedCashOriginal ,
					NetAllocatedCashUSD = STG.NetAllocatedCashUSD ,
					GrossUnallocatedCashOriginal = STG.GrossUnallocatedCashOriginal ,
					GrossUnallocatedCashUSD = STG.GrossUnallocatedCashUSD ,
					NetUnallocatedCashOriginal = STG.NetUnallocatedCashOriginal ,
					NetUnallocatedCashUSD = STG.NetUnallocatedCashUSD
			FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT LKP
					JOIN EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS STG ON LKP.LPolicyLiabilityCustomInstalmentKEY = STG.LPolicyLiabilityCustomInstalmentKEY
			---on liability custom instalment key





			UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossOutstandingDebtOriginal = ROUND(( GrossPremiumOCOurShareReporting
														   - GrossAllocatedCashOriginal ),
														 2)--Gross Cash Orig-Gross Cummulative Cash Original
					,
					GrossOutstandingDebtUSD = ROUND(( GrossPremiumUSDOurShareReporting
													  - GrossAllocatedCashUSD ), 2)--Gross Cash USD-Gross Cummulative Cash USD
					,
					NetOutstandingDebtOriginal = ROUND(( NetPremiumOCOurShareReporting
														 - NetAllocatedCashOriginal ), 2)--Net Cash Orig-Net Cummulative Cash Original
					,
					NetOutstandingDebtUSD = ROUND(( NetPremiumUSDOurShareReporting
													- NetAllocatedCashUSD ), 2)
			
			
		

			


			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01527N11AA'
					
					


			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01526E11AA'
					
			

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01759N12AA'
					AND PremiumCCY = 'CLF'
					AND DueDate <= @dt			

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01765F12AA'
					AND PremiumCCY = 'USD'
					AND DueDate <= @dt	



			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD =	0
			WHERE   SectionReference = 'P01973B12AA'
					AND PremiumCCY = 'CAD'
					AND DueDate <= @dt	

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P02020J12AA'
					AND PremiumCCY = 'USD'
					AND DueDate <= @dt	

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01007V11AA'
					

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01008E11AA'
						
					
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01479F11AA'
					AND DueDate <= @dt	
					
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01274Z11AA'
					AND DueDate <= @dt	
					
		
					
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01140S11AA'
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P02441B12AA'
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01169B11AA'
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P00167F11AA'
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P02101Z12AA'
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01486G12AA' and allocationseq in (1,5);
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P02302N12AA','P02303B12AA');
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01065S11AA','P00933Z11AA');

-- add writeoffs

UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P00024E10AA' and allocationseq =2;
			


UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01055J11AA' and allocationseq =11;	

UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P00796N10AA' ;				
			
UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01056X11AA' and allocationseq =4;							

UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01606F11AA' and allocationseq =6;	

			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P00189Q10AA';
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P02940X13AA' and allocationseq in (1,2);	
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01130J12AA','P01246X12AA','P02169A12AA','P02170L12AA','P02171A12AA');
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P03014S13AA';
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01096B13AA';
			
				
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference = 'P01241V11AA';
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P02302N13AA','P02303B13AA','P03031C13AA');
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01085G12AA','P01465G12AA');
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P03025J13AA');
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01842C12AA');
			
			
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01666B13AA');
			
			

			
				UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P00039L10AA')
      
      	UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P02884B13AA')
      
      	UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P00918H11AA')
      
      	UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P00089B10AA')
      
 UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
		GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
		NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
		NetAllocatedCashUSD = NetOutstandingDebtUSD ,
		GrossOutstandingDebtOriginal = 0 ,
		GrossOutstandingDebtUSD = 0 ,
		NetOutstandingDebtOriginal = 0 ,
		NetOutstandingDebtUSD = 0
WHERE   
    SectionReference in ('P02283S13AA') and allocationseq in (5,6)
	
	UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P00461S12AA')
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P01749G12AA')
			
			UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
		GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
		NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
		NetAllocatedCashUSD = NetOutstandingDebtUSD ,
		GrossOutstandingDebtOriginal = 0 ,
		GrossOutstandingDebtUSD = 0 ,
		NetOutstandingDebtOriginal = 0 ,
		NetOutstandingDebtUSD = 0
WHERE   
    SectionReference in ('P02315D12AA') and allocationseq in (1,2,3,4)
	
	UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
			SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
					GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
					NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
					NetAllocatedCashUSD = NetOutstandingDebtUSD ,
					GrossOutstandingDebtOriginal = 0 ,
					GrossOutstandingDebtUSD = 0 ,
					NetOutstandingDebtOriginal = 0 ,
					NetOutstandingDebtUSD = 0
			WHERE   SectionReference in ('P03650D14AA')


-- 09/26/2014
UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P02800B13Aa', 'P01294K12Aa' )

UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P00638B13Aa' )
        AND AllocationSeq = 2


UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P02871K13Aa' )
        AND AllocationSeq = 6
		
		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P02633X14AA' )

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P01952B12AA' )
AND AllocationSeq in (26,27,28,29,30)

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P02974H13AA' )

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P03390H13CA' )    

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN (
'P02561F13AA',
'P00919V13AA',
'P03503F13AA',
'P02439B12AA',
'P03134A13AA',
'P01256D13AA',
'P00468N11AA',
'P04296D14AA',
'P05407D14AA',
'P05407D14BA',
'P05708K14AA',
'P02960J14AA',
'P02302N14AA',
'P02921Q14AA',
'P06305N14CA',
'P02490C14AA',
'P00719K13AA',
'P04954Q14AA',
'P03031C14AA',
'P00007X10AA',
'P04917S14AA',
'P04163H14AA',
'P06824B15AA',
'P07049J15AA',
'P07443L15AA',
'P00001H11AA',
'P00001H12AA',
'P00167F14AA',
'P01708S13AA',
'P02531H13AA',
'P03573G14AA',
'P03582E13AA',
'P03584B13AA',
'P03596D14AA',
'P03758C14AA',
'P04546N14AA',
'P06395F14AA',
'P00175S14AA',
'P03432C14AA',
'P03563B14AA',
'P02693N13AA',
'P02693N14AA',
'P02693N15AA',
'P02766N14AA',
'P03963N14AA',
'P06513H14AA',
'P03640X14AA',
'P04446A14AA',
'P01085G14AA',
'P04259E14AA',
'P07812X15AA',
'P03846N15AA',
'P05412H14AA',
'P08433E15AA',
'P03784G14AA',
'P00022H14AA',
'P02315D14AA',
'P03369E14AA',
'P03973Z14AA',
'P04895N14AA',
'P05597J14AA',
'P03709B14AA',
'P05878E14AA',
'P07964V15AA',
'P03585J14AA',
'P04238E14AA',
'P03846N14AA',
'P04421G14AA',
'P04783X14AA',
'P02974H14AA',
'P05650B14AA',
'P04748S14AA',
'P08809H15AA',
'P04632G14AA',
'P00460G12AA',
'P01750Z12AA',
'P01751G12AA',
'P06388E14AA',
'P00918H13AA',
'P08386F15AA',
'P00175S13AA',
'P02849Z14AA',
'P03750V14AA',
'P03825N14AA',
'P04228Z14AA',
'P08652Q15AA',
'P03905Q13AA',
'P03903X14AA',
'P02499V14AA',
'P04259E15AA',
'P00107K15AA',
'P09389J15AA',
'P05050D14AA',
'P04132C14AA',
'P05293X14AA',
'P05972H14AA',
'P02287H12AA',
'P03582E14AA',
'P03574S14AA',
'P03549Z14AA',
'P03750V15AA',
'P04003A14AA',
'P05041F14AA',
'P08489D15AA',
'P05661S15AA',
'P08584S15AA',
'P06830Q14AA',
'P02666A14AA',
'P04749D14AA',
'P05332G14AA',
'P03777F14AA',
'P11459X15AA',
'P02302N15AA',
'P02303B15AA',
'P03031C15AA',
'P06996L15AA',
'P06250H14AA',
'P03386L14AA',
'P05176X14AA',
'P02960J15AA',
'P05407D15BA',
'P09461E15AA'
)    

		
	


		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P07621J15AA' )
AND AllocationSeq =1

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P06509L14AA' )
AND AllocationSeq in (4,6)

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P00001H14AA' )
AND AllocationSeq =3

		UPDATE  EDW_PREPROD..LOOKUP_LLOYDS_POLICY_DEBT
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
WHERE   SectionReference IN ( 'P04217E14AA' )


--write offs from MDS

--specific liabilities
UPDATE  pd
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT pd
inner join EDW_PREPROD.dbo.VW_MDM_CREDIT_CONTROL_WRITE_OFFS wo on
pd.sectionreference=wo.section_reference and pd.lpolicyliabilitycustominstalmentkey= wo.installment_key
-- only records that don't have specific write-off amounts -- 
WHERE wo.ccy_code IS NULL AND wo.writeoff_amount_original IS NULL AND wo.writeoff_amount_usd IS NULL

UPDATE  pd
SET     GrossAllocatedCashOriginal = wo.writeoff_amount_original ,
        GrossAllocatedCashUSD = wo.writeoff_amount_usd ,
        NetAllocatedCashOriginal = wo.writeoff_amount_original ,
        NetAllocatedCashUSD = wo.writeoff_amount_usd ,
        GrossOutstandingDebtOriginal = GrossOutstandingDebtOriginal - wo.writeoff_amount_original ,
        GrossOutstandingDebtUSD = GrossOutstandingDebtUSD - wo.writeoff_amount_usd ,
        NetOutstandingDebtOriginal = NetOutstandingDebtOriginal - wo.writeoff_amount_original ,
        NetOutstandingDebtUSD = NetOutstandingDebtUSD - wo.writeoff_amount_usd
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT pd
inner join EDW_PREPROD.dbo.VW_MDM_CREDIT_CONTROL_WRITE_OFFS wo on
pd.sectionreference=wo.section_reference and pd.lpolicyliabilitycustominstalmentkey= wo.installment_key
-- only records that have specific write-off amounts -- 
WHERE wo.ccy_code IS NOT NULL AND wo.writeoff_amount_original between -14000000000 AND 14000000000 AND wo.writeoff_amount_usd BETWEEN -1000000 AND 1000000
AND WO.section_reference NOT IN ('P03295V13BA','P03306E16AA','P04895N15AA','P08088D16AA','P09407Z16AA','P10067V16AA','P11306K17AA','P14941G16AA','P18287E17AA')


--whole sections
UPDATE  pd
SET     GrossAllocatedCashOriginal = GrossOutstandingDebtOriginal ,
        GrossAllocatedCashUSD = GrossOutstandingDebtUSD ,
        NetAllocatedCashOriginal = NetOutstandingDebtOriginal ,
        NetAllocatedCashUSD = NetOutstandingDebtUSD ,
        GrossOutstandingDebtOriginal = 0 ,
        GrossOutstandingDebtUSD = 0 ,
        NetOutstandingDebtOriginal = 0 ,
        NetOutstandingDebtUSD = 0
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT pd
inner join EDW_PREPROD.dbo.VW_MDM_CREDIT_CONTROL_WRITE_OFFS wo on
pd.sectionreference=wo.section_reference and wo.installment_key is NULL
-- only records that don't have specific write-off amounts -- 
WHERE wo.ccy_code IS NULL AND wo.writeoff_amount_original IS NULL AND wo.writeoff_amount_usd IS NULL

UPDATE  pd
SET     GrossAllocatedCashOriginal = wo.writeoff_amount_original ,
        GrossAllocatedCashUSD = wo.writeoff_amount_usd ,
        NetAllocatedCashOriginal = wo.writeoff_amount_original ,
        NetAllocatedCashUSD = wo.writeoff_amount_usd ,
        GrossOutstandingDebtOriginal = GrossOutstandingDebtOriginal - wo.writeoff_amount_original ,
        GrossOutstandingDebtUSD = GrossOutstandingDebtUSD - wo.writeoff_amount_usd ,
        NetOutstandingDebtOriginal = NetOutstandingDebtOriginal - wo.writeoff_amount_original ,
        NetOutstandingDebtUSD = NetOutstandingDebtUSD - wo.writeoff_amount_usd
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT pd
inner join EDW_PREPROD.dbo.VW_MDM_CREDIT_CONTROL_WRITE_OFFS wo on
pd.sectionreference=wo.section_reference and wo.installment_key is NULL
-- only records that have specific write-off amounts -- 
WHERE wo.ccy_code IS NOT NULL AND wo.writeoff_amount_original between -14000000000 AND 14000000000 AND wo.writeoff_amount_usd BETWEEN -1000000 AND 1000000
AND WO.section_reference NOT IN ('P03295V13BA','P03306E16AA','P04895N15AA','P08088D16AA','P09407Z16AA','P10067V16AA','P11306K17AA','P14941G16AA','P18287E17AA')
;

--add endorsement version and reason
with endorsementversion as
(select 
d.lPolicyLiabilityKey, 
a.nversion,
b.sReason
from src_lloyds_db.dbo.policy a
inner join src_lloyds_db.dbo.policyactivity b on a.lpolicykey =b.lPolicyKey
inner join src_lloyds_db.dbo.policysection c  on  b.lPolicyActivityKey =c.lPolicyActivityKey
inner join src_lloyds_db.dbo.PolicyLiability d on c.lPolicySectionKey =d.lPolicySectionKey)

update pd
set
pd.endorsement_version=er.nversion,
pd.endorsement_reason=er.sReason
from
EDW_PREPROD.dbo.lookup_lloyds_policy_debt pd inner join endorsementversion er
on er.lPolicyLiabilityKey=pd.lPolicyLiabilityKey;

--add credit control write off policy note
with policynote as
(SELECT 
p.sPolicyReference,
ebd.sDescription as Policy_Note_50,
ebd.blobData as Policy_Note_Full
FROM src_lloyds_db.dbo.Policy p
INNER JOIN src_lloyds_db.dbo.PolicyNote pn
ON pn.lPolicyKey = p.lPolicyKey
INNER JOIN src_lloyds_db.dbo.TypeOfPolicyNote topn
ON topn.lTypeOfPolicyNoteKey = pn.lTypeOfPolicyNoteKey
INNER JOIN src_lloyds_db.dbo.EntityBlobData ebd
ON ebd.lEntityBlobDataKey = pn.lNotesBlob
WHERE topn.sCode ='WOFF')

update pd
set
pd.policy_note_short=pn.Policy_Note_50,
pd.policy_note_long=cast(pn.Policy_Note_Full as varchar(4000))
from
EDW_PREPROD.dbo.lookup_lloyds_policy_debt pd inner join policynote pn
on left(pd.sectionreference,10)=pn.sPolicyReference collate database_default;

--add latest credit control comment
with creditcomment as
(select * from
(select  
a.spolicyreference,
b.sComments,
rank() over (partition by a.spolicyreference order by b.lpolicycommentkey desc) as rankcomm
from  
src_lloyds_db.dbo.Policy a
inner join src_lloyds_db.dbo.PolicyComments b on a.lPolicyKey = b.lpolicykey) as cte
where rankcomm=1)

update pd
set
pd.credit_control_comment=cast(cc.sComments as varchar(4000))
from
EDW_PREPROD.dbo.lookup_lloyds_policy_debt pd inner join creditcomment cc
on left(pd.sectionreference,10)=cc.spolicyreference collate database_default;
	
			
			/* End of Logic */
			
						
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

        SET @v_user_message = 'Error: Updating LOOKUP_LLOYDS_POLICY_DEBT '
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


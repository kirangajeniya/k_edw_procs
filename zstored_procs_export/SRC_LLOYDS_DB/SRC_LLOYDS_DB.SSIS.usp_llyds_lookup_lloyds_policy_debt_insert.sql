-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_policy_debt_insert

CREATE   PROCEDURE ssis.usp_llyds_lookup_lloyds_policy_debt_insert
AS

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
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

			DECLARE @vs_print_message NVARCHAR(2000)= ''

			DECLARE @vdt_current_Date AS DATETIME

			SET @vdt_current_Date = GETDATE()

			
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT

			INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT
					( lOriginalPolicySectionKey ,
					  lPolicyLiabilityKey ,
					  LPolicyLiabilityCustomInstalmentKEY ,
					  lLiabilityPremiumCcyKey ,
					  lTypeOfPremiumBasisKey ,
					  SectionReference ,
					  PremiumCCY ,
					  PremiumType ,
					  PremiumTypeDesc ,
					  PremiumBasis ,
					  PremiumBasisDesc ,
					  d100PCPremiumOC ,
					  DeductionsTotal ,
					  PremiumInstalment ,
					  InstalmentPC ,
					  InstalmentInceptionDate ,
					  TermsOfTrade ,
					  DueDate ,
					  OriginalPremiumRateOfExchange ,
					  WrittenLinePC ,
					  EstimatedLinePC ,
					  SignedLinePC ,
					  OrderPC ,
					  Gross_PremiumOCOurShareSigned ,
					  DeductionsOCOurShareSigned ,
					  Net_PremiumOCOurShareSigned ,
					  GrossPremiumUSDOurShare_Signed ,
					  DeductionsUSDOurShareSigned ,
					  NetPremiumUSDOurShareSigned ,
					  GrossPremiumOCOurShareReporting ,
					  DeductionsOCOurShareReporting ,
					  NetPremiumOCOurShareReporting ,
					  GrossPremiumUSDOurShareReporting ,
					  DeductionsUSDOurShareReporting ,
					  NetPremiumUSDOurShareReporting ,
					  SectionStatus ,
					  ActualSignedLinePC ,
					  GrossAllocatedCashOriginal ,
					  GrossAllocatedCashUSD ,
					  NetAllocatedCashOriginal ,
					  NetAllocatedCashUSD ,
					  GrossOutstandingDebtOriginal ,
					  GrossOutstandingDebtUSD ,
					  NetOutstandingDebtOriginal ,
					  NetOutstandingDebtUSD ,
					  GrossUnallocatedCashOriginal ,
					  GrossUnallocatedCashUSD ,
					  NetUnallocatedCashOriginal ,
					  NetUnallocatedCashUSD ,
					  AllocationSeq
					)
					SELECT  lOriginalPolicySectionKey ,
							lPolicyLiabilityKey ,
							LPolicyLiabilityCustomInstalmentKEY ,
							lLiabilityPremiumCcyKey ,
							lTypeOfPremiumBasisKey ,
							SectionReference ,
							PremiumCCY ,
							PremiumType ,
							PremiumTypeDesc ,
							PremiumBasis ,
							PremiumBasisDesc ,
							d100PCPremiumOC ,
							DeductionsTotal ,
							PremiumInstalment ,
							InstalmentPC ,
							InstalmentInceptionDate ,
							TermsOfTrade ,
							DueDate ,
							OriginalPremiumRateOfExchange ,
							WrittenLinePC ,
							EstimatedLinePC ,
							SignedLinePC ,
							OrderPC ,
							Gross_PremiumOCOurShareSigned ,
							DeductionsOCOurShareSigned ,
							Net_PremiumOCOurShareSigned ,
							GrossPremiumUSDOurShare_Signed ,
							DeductionsUSDOurShareSigned ,
							NetPremiumUSDOurShareSigned ,
							GrossPremiumOCOurShareReporting ,
							DeductionsOCOurShareReporting ,
							NetPremiumOCOurShareReporting ,
							GrossPremiumUSDOurShareReporting ,
							DeductionsUSDOurShareReporting ,
							NetPremiumUSDOurShareReporting ,
							SectionStatus ,
							ActualSignedLinePC ,
							GrossAllocatedCashOriginal ,
							GrossAllocatedCashUSD ,
							NetAllocatedCashOriginal ,
							NetAllocatedCashUSD ,
							GrossOutstandingDebtOriginal ,
							GrossOutstandingDebtUSD ,
							NetOutstandingDebtOriginal ,
							NetOutstandingDebtUSD ,
							GrossUnallocatedCashOriginal ,
							GrossUnallocatedCashUSD ,
							NetUnallocatedCashOriginal ,
							NetUnallocatedCashUSD ,
							AllocationSeq
					FROM    SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_PolicyDebt;

--start of code to put fixed deductions and additions into the premiums					
with
fixeddeds_temp1 as
(select a.sPolicyReference,a.lPolicyLiabilityKey,a.LPolicyLiabilityCustomInstalmentKEY,a.SCCY,
sum(case when a.type_ind = 'D' then +1 else -1 end*a.FixedDeduction_orig_signed) as FixedDeduction_orig_signed,
sum(case when a.type_ind = 'D' then +1 else -1 end*a.fixeddeduction_usd_signed) as fixeddeduction_usd_signed,
sum(case when a.type_ind = 'D' then +1 else -1 end*a.FixedDeduction_orig_reporting) as FixedDeduction_orig_reporting,
sum(case when a.type_ind = 'D' then +1 else -1 end*a.fixeddeduction_usd_reporting) as fixeddeduction_usd_reporting
from
(SELECT 
p.sPolicyReference,
pl.lPolicyLiabilityKey,
PLCI.LPolicyLiabilityCustomInstalmentKEY,
c.SCCY,
case when pld.DeductionPC =0 then 'D' else 'A' end as type_ind, --indicate fixed deduction or addition
sum((CASE when pld.DeductionPC = 0 and pld.bAddition = -1 THEN -1 ELSE 1 END*pld.ddeductionamounts/100) * plci.namountpc) AS FixedDeduction_orig_signed,
sum(((CASE when pld.DeductionPC = 0 and pld.bAddition = -1 THEN -1 ELSE 1 END*pld.ddeductionamounts/100) * plci.namountpc) / dpolicyinterestdeductionroe) as fixeddeduction_usd_signed,
sum((CASE when pld.DeductionPC = 0 and pld.bAddition = -1 THEN -1 ELSE 1 END*case pld.ddeductionamounts when 0 then pld.ddeductionamountw else pld.ddeductionamounts end /100) * plci.namountpc) AS FixedDeduction_orig_reporting,
sum(((CASE when pld.DeductionPC = 0 and pld.bAddition = -1 THEN -1 ELSE 1 END*case pld.ddeductionamounts when 0 then pld.ddeductionamountw else pld.ddeductionamounts end/100) * plci.namountpc) / dpolicyinterestdeductionroe) as fixeddeduction_usd_reporting
FROM 
SRC_LLOYDS_DB.dbo.Policy p 
inner join SRC_LLOYDS_DB.dbo.PolicySection ps ON P.lPolicyKey = PS.lPolicyKey and p.lActivePolicyActivityKey = PS.lPolicyActivitykey
inner join SRC_LLOYDS_DB.dbo.PolicyLiability pl ON ps.lPolicySectionKey = pl.lPolicySectionKey 
INNER JOIN SRC_LLOYDS_DB.dbo.v_PolicyLiabilityDeduction pld on pld.lpolicyliabilitykey = pl.lpolicyliabilitykey
inner join SRC_LLOYDS_DB.dbo.PolicyLiabilityCustomInstalment PLCI ON PL.lPolicyLiabilityKey = PLCI.lPolicyLiabilityKey
inner join src_lloyds_db.dbo.currency c on pld.lPolicyInterestDeductionCcyKey=c.LCURRENCYKEY
WHERE 
pld.DeductionPC = 0 or pld.bAddition=-1 
group by
p.sPolicyReference,
pl.lPolicyLiabilityKey,
PLCI.LPolicyLiabilityCustomInstalmentKEY,
case when pld.DeductionPC =0 then 'D' else 'A' end,
c.SCCY
having sum((case pld.ddeductionamounts when 0 then pld.ddeductionamountw else pld.ddeductionamounts end /100) * plci.namountpc)  <>0
) a
group by a.sPolicyReference,a.lPolicyLiabilityKey,a.LPolicyLiabilityCustomInstalmentKEY,a.SCCY
),
fixeddeds_temp2 AS (
    SELECT sPolicyReference,lPolicyLiabilityKey,LPolicyLiabilityCustomInstalmentKEY,SCCY
	,sum(FixedDeduction_orig_signed) OVER (PARTITION BY sPolicyReference ) AS FixedDeduction_orig_signed
	,sum(fixeddeduction_usd_signed) OVER (PARTITION BY sPolicyReference ) AS fixeddeduction_usd_signed  
	,sum(FixedDeduction_orig_reporting) OVER (PARTITION BY sPolicyReference ) AS FixedDeduction_orig_reporting
    ,sum(fixeddeduction_usd_reporting) OVER (PARTITION BY sPolicyReference ) AS fixeddeduction_usd_reporting
	,row_number() over(partition by sPolicyReference order by LPolicyLiabilityCustomInstalmentKEY) as rn   
    FROM fixeddeds_temp1
), 
fixeddeds as
(select sPolicyReference,lPolicyLiabilityKey,LPolicyLiabilityCustomInstalmentKEY,SCCY, 
case when rn=1 then FixedDeduction_orig_signed else 0 end as FixedDeduction_orig_signed, 
case when rn=1 then fixeddeduction_usd_signed else 0 end as fixeddeduction_usd_signed, 
case when rn=1 then FixedDeduction_orig_reporting else 0 end as FixedDeduction_orig_reporting, 
case when rn=1 then fixeddeduction_usd_reporting else 0 end as fixeddeduction_usd_reporting 
from fixeddeds_temp2  
)
update pd
set
pd.DeductionsOCOurShareSigned = pd.DeductionsOCOurShareSigned + fd.FixedDeduction_orig_signed,
pd.Net_PremiumOCOurShareSigned = pd.Net_PremiumOCOurShareSigned - fd.FixedDeduction_orig_signed,
pd.DeductionsUSDOurShareSigned = pd.DeductionsUSDOurShareSigned + fd.FixedDeduction_usd_signed,
pd.NetPremiumUSDOurShareSigned = pd.NetPremiumUSDOurShareSigned - fd.FixedDeduction_usd_signed,
pd.DeductionsOCOurShareReporting = pd.DeductionsOCOurShareReporting + fd.FixedDeduction_orig_reporting,
pd.NetPremiumOCOurShareReporting = pd.NetPremiumOCOurShareReporting - fd.FixedDeduction_orig_reporting,
pd.DeductionsUSDOurShareReporting = pd.DeductionsUSDOurShareReporting + fd.FixedDeduction_usd_reporting,
pd.NetPremiumUSDOurShareReporting = pd.NetPremiumUSDOurShareReporting - fd.FixedDeduction_usd_reporting
from
edw_preprod.dbo.lookup_lloyds_policy_debt pd
inner join fixeddeds fd on pd.LPolicyLiabilityCustomInstalmentKEY = fd.LPolicyLiabilityCustomInstalmentKEY and pd.premiumccy=fd.sccy collate database_default;

			TRUNCATE TABLE EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			 

			INSERT  INTO EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
					( LPolicyLiabilityCustomInstalmentKEY ,
					  lOriginalPolicySectionKey ,
					  lPolicyLiabilityKey ,
					  lLiabilityPremiumCcyKey ,
					  SectionReference ,
					  PremiumCCY ,
					  PremiumType ,
					  PremiumTypeDesc ,
					  PremiumBasis ,
					  PremiumBasisDesc ,
					  d100PCPremiumOC ,
					  DeductionsTotal ,
					  PremiumInstalment ,
					  InstalmentPC ,
					  InstalmentInceptionDate ,
					  TermsOfTrade ,
					  DueDate ,
					  OriginalPremiumRateOfExchange ,
					  WrittenLinePC ,
					  EstimatedLinePC ,
					  SignedLinePC ,
					  OrderPC ,
					  Gross_PremiumOCOurShareSigned ,
					  DeductionsOCOurShareSigned ,
					  Net_PremiumOCOurShareSigned ,
					  GrossPremiumUSDOurShare_Signed ,
					  DeductionsUSDOurShareSigned ,
					  NetPremiumUSDOurShareSigned ,
					  SectionStatus ,
					  GrossAllocatedCashOriginal ,
					  GrossAllocatedCashUSD ,
					  NetAllocatedCashOriginal ,
					  NetAllocatedCashUSD ,
					  GrossOutstandingDebtOriginal ,
					  GrossOutstandingDebtUSD ,
					  NetOutstandingDebtOriginal ,
					  NetOutstandingDebtUSD ,
					  GrossUnallocatedCashOriginal ,
					  GrossUnallocatedCashUSD ,
					  NetUnallocatedCashOriginal ,
					  NetUnallocatedCashUSD ,
					  AllocationSeq ,
					  GrossCashOriginal ,
					  GrossCashUSD ,
					  NetCashOriginal ,
					  NetCashUSD ,
					  GrossPremiumOCOurShareSignedCummOriginal ,
					  GrossPremiumOCOurShareSignedCummUSD ,
					  NetPremiumOCOurShareSignedCummOriginal ,
					  NetPremiumOCOurShareSignedCummUSD ,
					  GrossPremiumOCOurShareSignedCummOriginalDiff ,
					  GrossPremiumOCOurShareSignedCummUSDDiff ,
					  NetPremiumOCOurShareSignedCummOriginalDiff ,
					  NetPremiumOCOurShareSignedCummUSDDiff
			        
			           
					)
					SELECT  LPolicyLiabilityCustomInstalmentKEY ,
							lOriginalPolicySectionKey ,
							lPolicyLiabilityKey ,
							lLiabilityPremiumCcyKey ,
							SectionReference ,
							PremiumCCY ,
							PremiumType ,
							PremiumTypeDesc ,
							PremiumBasis ,
							PremiumBasisDesc ,
							d100PCPremiumOC ,
							DeductionsTotal ,
							PremiumInstalment ,
							InstalmentPC ,
							InstalmentInceptionDate ,
							TermsOfTrade ,
							DueDate ,
							OriginalPremiumRateOfExchange ,
							WrittenLinePC ,
							EstimatedLinePC ,
							SignedLinePC ,
							OrderPC ,
							GrossPremiumOCOurShareReporting---instead of signed measures use reporting
							,
							DeductionsOCOurShareReporting ,
							NetPremiumOCOurShareReporting ,
							GrossPremiumUSDOurShareReporting ,
							DeductionsUSDOurShareReporting ,
							NetPremiumUSDOurShareReporting ,
							SectionStatus ,
							GrossAllocatedCashOriginal ,
							GrossAllocatedCashUSD ,
							NetAllocatedCashOriginal ,
							NetAllocatedCashUSD ,
							GrossOutstandingDebtOriginal ,
							GrossOutstandingDebtUSD ,
							NetOutstandingDebtOriginal ,
							NetOutstandingDebtUSD ,
							GrossUnallocatedCashOriginal ,
							GrossUnallocatedCashUSD ,
							NetUnallocatedCashOriginal ,
							NetUnallocatedCashUSD ,
							AllocationSeq ,
							0 AS GrossCashOriginal ,
							0 AS GrossCashUSD ,
							0 AS NetCashOriginal ,
							0 AS NetCashUSD ,
							0 AS GrossPremiumOCOurShareSignedCummOriginal ,
							0 AS GrossPremiumOCOurShareSignedCummUSD ,
							0 AS NetPremiumOCOurShareSignedCummOriginal ,
							0 AS NetPremiumOCOurShareSignedCummUSD ,
							0 AS GrossPremiumOCOurShareSignedCummOriginalDiff ,
							0 AS GrossPremiumOCOurShareSignedCummUSDDiff ,
							0 AS NetPremiumOCOurShareSignedCummOriginalDiff ,
							0 AS NetPremiumOCOurShareSignedCummUSDDiff
					FROM    
						EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT
					WHERE   
						DueDate <= @vdt_current_Date --exclude future due date records
						AND ActualSignedLinePC <> 0 --exclude records with 0 Actual Signed Line


			
			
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

        SET @v_user_message = 'Error: Inserting into LOOKUP_LLOYDS_POLICY_DEBT between '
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


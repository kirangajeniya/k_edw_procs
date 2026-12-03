-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_darwin_gross_premiums


CREATE PROCEDURE [legacy].[usp_load_darwin_gross_premiums]
AS 

/*
 *	Name:			SP.  AW_EDW.legacy.usp_load_darwin_gross_premiums
 *	Author:			Neil Reilly
 *	Date:			2011-05-07
 *	Description:	
 *	Revision:		7/13/12 tap Update to fix policies not being 100% fully earned WHEN  expired
 *	         		8/29/12 tap Change to select into,  combined gross and ceded tables into one table
 *	         		10/21/12 tap add transaction LOB to aw_edw.legacy.darwin_gross_premiums table
 *	         		11/1/12 tap Change query to use MAP_ORIGINAL_CURRENCY table instead of ATT_ORIG_CURR
 *	         		12/13/12 tap Add TransactionBranchGroup,  TransactionLOBName and TransactionProdDeptName
 *	         		01/30/13 tap Performance tune
 *	         		02/05/13 tap Only load premiums for acct periods > last earnings acct period loaded
 *	         		02/25/13 tap Add solvency_II_regulatory_key
 *	         		04/29/14 tap Increase size or reservegroup to varchar(50)
 *	         		06/30/15 tap Update for new fields for the Sun upgrade
 *	         		10/28/2015	Edwin Added 2 new columns: BROKERAGE,  AWAC_RI_OVERRIDE  
 *	         		11/11/15 tap Update for International US Business type
 *	         		11/13/15 tap change where clause to use rs.accounting_period_date to filter current transactions
 *	         		04/06/16 Edwin 3 new columns added (REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2, ORIGN_BRKR_CD)
 *	         		9/27/16 tap Add TransactionREVCD
 *	         		3/7/17 tap Add GD8
 *	         		3/2/20 tap Update to use edw lookup tables
 *	         		9/30/24 tap Update to use MAP_TRANSACTION_ASLOB_EDW table
*/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100), 
        @v_last_processed_event_id BIGINT, 
        @v_max_event_id BIGINT, 
        @v_checkpoint BIGINT, 
        @v_process_start_datetime DATETIME, 
        @v_process_END_datetime DATETIME, 
        @v_rows_processed BIGINT, 
        @v_data_datetime DATETIME, 
        @v_user_message VARCHAR(8000), 
        @v_error INT, 
        @v_error_severity INT, 
        @v_error_state INT, 
        @v_object_name VARCHAR(50), 
        @v_summary_data_found INT = 0 ,
        @v_start_date DATETIME = '1/1/1900' ,
        @v_start_period VARCHAR(8) = '1900/01'

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        SELECT @v_start_period=etlData,@v_start_date=DateAdd(Month, 1, etlData + '/01')
            FROM EDW_Staging.dbo._ETLControl
            where etlKey = 'CededEarningsBuiltPeriod'

        DELETE FROM aw_edw.legacy.darwin_gross_premiums
            WHERE AccountPeriod > @v_start_period
            
        INSERT INTO aw_edw.legacy.darwin_gross_premiums
        
              (PolicyNumber
            , OriginalCurrencyCode
            , ParticipantCode
            , ParticipantName
            , TransactionBranchCode
            , TransactionBranchName
            , TransactionBranchGroup
            , TRANSACTION_ASLOB_NAME
            , AssumedDirectFlag
            , RiskLocationState
            , RiskLocationStateCode
            , RiskLocationCountry
            , TransactionInsurerCode
            , TransactionInsurerName
            , CededPolicyNumber
            , PolicySectionDetailCode
            , AdjAccountPeriod
            , ICP
            , RIPolicySectionDetailCode
            , ICP_FLAG
            , RIPolicySectionName
            , TransactionAssuredCode
            , TransactionAssuredName
            , TransactionICPFlag
            , TransactionICP
            , AccountPeriod
            , TransactionLOBCode
            , TransactionLOBName
            , TransactionProdDeptCode
            , TransactionProdDeptName
            , FinProdGroup
            , ReserveGroup
            , US_BUSINESS_TYPE
            , DRG_RESERVEMAPPINGKEY
            , DRG_POLICY_PRODUCT
            , DRG_GOAL_PRODUCT_GRP
            , DRG_PLAN_GROUP
            , DRG_LINE_OF_BUSINESS
            , DRG_ASSUMEDBUSINESS
            , DRG_v_type_of_org_id
            , DRG_PolicyInceptionDate
            , DRG_PolicyExpiryDate
            , DRG_COVERAGE
            , C2
            , C4
            , C5
            , C6
            , C7
            , C8
            , C9
            , C10
            , C11
            , C12
            , C13
            , C14
            , C15
            , C16
            , C17
            , AWAC_RI_OVERRIDE_USD
            , CEDED_AWAC_RI_OVERRRIDE_USD
            , CEDED_TAX_USD
            , CEDED_PREM_TAX_DED_USD
            , CEDED_PREM_ORIG
            , CEDED_NET_PREM_ORIG
            , CEDED_ACQUISITION_COST_ORIG
            , CEDING_COMMISSION_ORIG
            , SUBJECTPREMIUM_USD
            , SUBJECTPREMIUM
            , solvency_II_regulatory_key
            , MBU
            , L01
            , L02
            , L03
            , L04
            , L05
            , L06
            , L07
            , L08
            , L09
            , L10
            , GD1
            , GD8
            , RPTCURR1_CD
            , RPTCURR1
            , RPTCURR2_CD
            , RPTCURR2
            , BROKERAGE
            , AWAC_RI_OVERRIDE
            , REINSDESIGNATIONCODE1 
            , REINSDESIGNATIONCODE2 
            , ORIGN_BRKR_CD
            , TransactionREVCD	
			)
              
        SELECT  MP_POL.PLCY_NBR, 
                ATT_ORIG_CURR.ORIG_CURR_CD, 
                RTRIM(ATT_PART.PART_CD), 
                ATT_PART.PART_NAME, 
                MAP_TRX_BRCH.TXN_BRCH_CD, 
                MAP_TRX_BRCH.TXN_BRCH_NAME, 
                BrchGrp.BranchGroup, 
                TRANSACTION_ASLOB_NAME, 
                MP_POL.ASSMD_DIRECT_NAME, 
                MP_POL.RISK_LOC_ST_NAME, 
                MP_POL.RISK_LOC_ST_CD, 
                MP_POL.RISK_LOC_CTRY_NAME, 
                TRX_INSURER.TRANSACTION_INSURER_CODE, 
                TRX_INSURER.TRANSACTION_INSURER_NAME, 
                MP_RI.PLCY_NBR, 
                MP_POL.MSTR_PLCY_CD_2, 
                REPLACE(ADJ_ACCT_PERIOD.MONTH_CODE,  'M',  '/'), 
                ATT_PLCY.ICP, 
                CASE  WHEN  MP_RI.PLCY_NBR = 'Uncoded' THEN  'Not classified at this level' ELSE MP_RI.BE_ID + '001' END, 
                ATT_PLCY.ICP_FLAG, 
                MP_RI.PLCY_SECT_NAME, 
                TRX_ASSURED.TRANSACTION_ASSURED_CODE, 
                TRX_ASSURED.TRANSACTION_ASSURED_NAME, 
                TransactionICPFlag, 
                CONVERT(DECIMAL(7, 5), TransactionICP), 
                REPLACE(MT_AP.MONTH_CODE,  'M',  '/'), 
                RTRIM(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN), 
                RTRIM(MAP_TRANS_LOB.TRANSACTION_LOB_NAME), 
                RS.TXN_PROD_DEPT_CD, 
                RS.TXN_PROD_DEPT_NM, 
                RS.FINPRODGROUP, 
                RS.RESERVEGROUP, 
                CASE	WHEN  RS.BUSINESSTYPECODE = 'B' THEN  'Brokerage'
						WHEN  RS.BUSINESSTYPECODE = 'S' THEN  'Specialty'
						WHEN  RS.BUSINESSTYPECODE = 'I' THEN  'International' ELSE null END, 
                V_DARWIN_TRX.RESERVEMAPPINGKEY, 
                V_DARWIN_TRX.POLICY_PRODUCT, 
                V_DARWIN_TRX.GOAL_PRODUCT_GRP, 
                V_DARWIN_TRX.PLAN_GROUP, 
                V_DARWIN_TRX.LINE_OF_BUSINESS, 
                V_DARWIN_TRX.ASSUMEDBUSINESS, 
                V_DARWIN_TRX.v_type_of_org_id, 
                V_DARWIN_TRX.POLICY_EFF_DATE, 
                V_DARWIN_TRX.POLICY_EXP_DATE, 
                V_DARWIN_TRX.COVERAGE, 
                SUM(RS.PREMIUMUSD), 
                SUM(RS.CEDEDPREMIUMUSD), 
                SUM(RS.PREMIUMUSD) + SUM(RS.CEDEDPREMIUMUSD), 
                SUM(RS.NETPREMIUMUSD), 
                SUM(RS.CEDEDNETPREMIUMUSD), 
                SUM(RS.CEDING_COMMISSION_USD), 
                SUM(RS.BROKERAGEUSD), 
                SUM(RS.CEDED_BROKERAGE_USD), 
                SUM(RS.COMMISSIONUSD), 
                SUM(RS.CEDED_COMMISSION_USD), 
                SUM(RS.ACQUISITION_COST_USD), 
                SUM(RS.CEDED_ACQUISITION_COST_US), 
                SUM(RS.PREMIUM), 
                SUM(RS.COMMISION), 
                SUM(RS.ACQUISITIONCOST), 
                SUM(RS.AWAC_RI_OVERRIDE_USD), 
                SUM(RS.CEDED_AWAC_RI_OVERRRIDE_U), 
                SUM(RS.CEDED_TAX_USD), 
                SUM(RS.CEDED_PREM_TAX_DED_USD), 
                SUM(RS.CEDEDPREMIUM), 
                SUM(RS.CEDEDNETPREMIUM), 
                SUM(RS.CEDED_ACQUISITION_COST), 
                SUM(RS.CEDING_COMMISSION), 
                SUM(ISNULL(RS.DRW_SUBJECT_PREMIUM_USD, 0)), 
                SUM(ISNULL(RS.DRW_SUBJECT_PREMIUM_ORIG, 0)), 
                RS.solvency_II_regulatory_key, 
                RS.MBU, 
                RS.L01, 
                RS.L02, 
                RS.L03, 
                RS.L04, 
                RS.L05, 
                RS.L06, 
                RS.L07, 
                RS.L08, 
                RS.L09, 
                RS.L10, 
                RS.GD1, 
                RS.GD8, 
                RS.RPTCURR1_CD, 
                RS.RPTCURR1, 
                RS.RPTCURR2_CD, 
                RS.RPTCURR2,    
                SUM(RS.BROKERAGE),
                SUM(RS.AWAC_RI_OVERRIDE),
                RS.REINSDESIGNATIONCODE1,
                RS.REINSDESIGNATIONCODE2,
                ISNULL(OBRK.ORIGN_BRKR_CD ,'-9999'),
                case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end

        FROM    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS
        
                INNER JOIN SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC V_DARWIN_TRX ON RS.DARWIN_TRX_ID = V_DARWIN_TRX.DARWIN_TRX_ID COLLATE DATABASE_DEFAULT
                                                              AND RS.COVERAGE = V_DARWIN_TRX.COVERAGE COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP_POL ON RS.DIRECT_MSTR_PLCY_OID = MP_POL.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MP_POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MP_RI ON RS.CEDED_MSTR_PLCY_OID = MP_RI.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_rev_cd REV ON RS.REV_CD_OID = REV.OLD_BE_ID AND REV.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ATT_ORIG_CURR ON RS.ORIG_ORIG_CURR_OID = ATT_ORIG_CURR.BE_ID AND ATT_ORIG_CURR.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW ATT_PART ON RS.PART_OID = ATT_PART.BE_ID AND ATT_PART.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MP_TASLOB ON RS.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID AND MP_TASLOB.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME ADJ_ACCT_PERIOD ON RS.ADJ_ACCT_PERIOD_MONTH__OI = ADJ_ACCT_PERIOD.BE_ID AND ADJ_ACCT_PERIOD.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRX_ASSURED ON RS.TRANSACTION_ASSURED_OID = TRX_ASSURED.BE_ID AND TRX_ASSURED.END_DATE = '12/31/9999'
                LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON RS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE ='12/31/9999'
                LEFT OUTER JOIN EDW_STAGING.dbo.tmp_Branches BrchGrp ON MAP_TRX_BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
                                                              
        where rs.accounting_period_date >= @v_start_date and rs.source_key = 3 and
        
             (PREMIUMUSD <> 0 or NETPREMIUMUSD <> 0 or BROKERAGEUSD <> 0 or COMMISSIONUSD <> 0 or ACQUISITION_COST_USD <> 0 or PREMIUM <> 0 or COMMISION <> 0 or ACQUISITIONCOST <> 0 or
              CEDEDPREMIUMUSD <> 0 or CEDEDNETPREMIUMUSD <> 0 or CEDING_COMMISSION_USD <> 0 or CEDED_BROKERAGE_USD <> 0 or CEDED_COMMISSION_USD <> 0 or CEDED_ACQUISITION_COST_US <> 0 or 
              AWAC_RI_OVERRIDE_USD <> 0 or CEDED_AWAC_RI_OVERRRIDE_U <> 0 or CEDED_TAX_USD <> 0 or CEDED_PREM_TAX_DED_USD <> 0 or CEDEDPREMIUM <> 0 or CEDEDNETPREMIUM <> 0 or
              CEDED_ACQUISITION_COST <> 0 or CEDING_COMMISSION <> 0 or DRW_SUBJECT_PREMIUM_USD <> 0 or DRW_SUBJECT_PREMIUM_ORIG <> 0 or BROKERAGE <> 0 or AWAC_RI_OVERRIDE <> 0)

        GROUP BY MP_POL.PLCY_NBR, 
                 MP_POL.MSTR_PLCY_CD_2, 
                 MP_POL.ASSMD_DIRECT_NAME, 
                 MP_POL.RISK_LOC_ST_NAME, 
                 MP_POL.RISK_LOC_ST_CD, 
                 MP_POL.RISK_LOC_CTRY_NAME, 
                 MP_RI.PLCY_NBR, 
                 CASE  WHEN  MP_RI.PLCY_NBR = 'Uncoded' THEN  'Not classified at this level' ELSE MP_RI.BE_ID + '001' END, 
                 MP_RI.PLCY_SECT_NAME, 
                 ATT_PLCY.ICP, 
                 ATT_PLCY.ICP_FLAG, 
                 MAP_TRX_BRCH.TXN_BRCH_CD, 
                 MAP_TRX_BRCH.TXN_BRCH_NAME, 
                 BrchGrp.BranchGroup, 
                 ATT_ORIG_CURR.ORIG_CURR_CD, 
                 RTRIM(ATT_PART.PART_CD), 
                 ATT_PART.PART_NAME, 
                 TRANSACTION_ASLOB_NAME, 
                 TRX_INSURER.TRANSACTION_INSURER_CODE, 
                 TRX_INSURER.TRANSACTION_INSURER_NAME, 
                 TRX_ASSURED.TRANSACTION_ASSURED_CODE, 
                 TRX_ASSURED.TRANSACTION_ASSURED_NAME, 
                 TransactionICPFlag, 
                 TransactionICP, 
                 ADJ_ACCT_PERIOD.MONTH_CODE, 
                 MT_AP.MONTH_CODE, 
                 RTRIM(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN),  
                 RTRIM(MAP_TRANS_LOB.TRANSACTION_LOB_NAME),  
                 RS.TXN_PROD_DEPT_CD, 
                 RS.TXN_PROD_DEPT_NM, 
                 RS.FINPRODGROUP, 
                 RS.RESERVEGROUP, 
                 CASE WHEN  RS.BUSINESSTYPECODE = 'B' THEN 'Brokerage'
                      WHEN  RS.BUSINESSTYPECODE = 'S' THEN 'Specialty'
                      WHEN  RS.BUSINESSTYPECODE = 'I' THEN 'International' ELSE null END, 
                 V_DARWIN_TRX.RESERVEMAPPINGKEY, 
                 V_DARWIN_TRX.POLICY_PRODUCT, 
                 V_DARWIN_TRX.GOAL_PRODUCT_GRP, 
                 V_DARWIN_TRX.PLAN_GROUP, 
                 V_DARWIN_TRX.LINE_OF_BUSINESS, 
                 V_DARWIN_TRX.ASSUMEDBUSINESS, 
                 V_DARWIN_TRX.v_type_of_org_id, 
                 V_DARWIN_TRX.POLICY_EFF_DATE, 
                 V_DARWIN_TRX.POLICY_EXP_DATE, 
                 V_DARWIN_TRX.COVERAGE, 
                 RS.solvency_II_regulatory_key, 
                 RS.MBU, 
                 RS.L01, 
                 RS.L02, 
                 RS.L03, 
                 RS.L04, 
                 RS.L05, 
                 RS.L06, 
                 RS.L07, 
                 RS.L08, 
                 RS.L09, 
                 RS.L10, 
                 RS.GD1, 
                 RS.GD8, 
                 RS.RPTCURR1_CD, 
                 RS.RPTCURR1, 
                 RS.RPTCURR2_CD, 
                 RS.RPTCURR2,
                 RS.REINSDESIGNATIONCODE1,
                 RS.REINSDESIGNATIONCODE2,
                 OBRK.ORIGN_BRKR_CD,
                 case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end		      
                 
        HAVING  SUM(RS.PREMIUMUSD) <> 0 or
                SUM(RS.CEDEDPREMIUMUSD) <> 0 or
                SUM(RS.NETPREMIUMUSD) <> 0 or
                SUM(RS.CEDEDNETPREMIUMUSD) <> 0 or
                SUM(RS.CEDING_COMMISSION_USD) <> 0 or
                SUM(RS.BROKERAGEUSD) <> 0 or
                SUM(RS.CEDED_BROKERAGE_USD) <> 0 or
                SUM(RS.COMMISSIONUSD) <> 0 or
                SUM(RS.CEDED_COMMISSION_USD) <> 0 or
                SUM(RS.ACQUISITION_COST_USD) <> 0 or
                SUM(RS.CEDED_ACQUISITION_COST_US) <> 0 or
                SUM(RS.PREMIUM) <> 0 or
                SUM(RS.COMMISION) <> 0 or
                SUM(RS.ACQUISITIONCOST) <> 0 or
                SUM(RS.AWAC_RI_OVERRIDE_USD) <> 0 or
                SUM(RS.CEDED_AWAC_RI_OVERRRIDE_U) <> 0 or
                SUM(RS.CEDED_TAX_USD) <> 0 or
                SUM(RS.CEDED_PREM_TAX_DED_USD) <> 0 or
                SUM(RS.CEDEDPREMIUM) <> 0 or
                SUM(RS.CEDEDNETPREMIUM) <> 0 or
                SUM(RS.CEDED_ACQUISITION_COST) <> 0 or
                SUM(RS.CEDING_COMMISSION) <> 0 or 
                SUM(RS.DRW_SUBJECT_PREMIUM_USD) <> 0 or
                SUM(RS.DRW_SUBJECT_PREMIUM_ORIG) <> 0 or
                SUM(RS.BROKERAGE) <> 0 or
                SUM(RS.AWAC_RI_OVERRIDE) <> 0

		
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_END_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id, 
                                         @v_max_event_id)
            
		SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name, 
            @pn_rows_processed = @v_rows_processed, 
            @pdt_data_datetime = @v_data_datetime, 
            @pdt_process_start_datetime = @v_process_start_datetime, 
            @pdt_process_END_datetime = @v_process_END_datetime, 
            @pn_error_number = @v_error,  @ps_comment = NULL, 
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END  TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END 

        SET @v_process_END_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name, 
            @pn_rows_processed = @v_rows_processed, 
            @pdt_process_start_datetime = @v_process_start_datetime, 
            @pdt_data_datetime = @v_data_datetime, 
            @pdt_process_END_datetime = @v_process_END_datetime, 
            @pn_error_number = @v_error,  @ps_comment = @v_user_message, 
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name, 
            @object_name = @v_object_name,  @user_message = @v_user_message, 
            @status = 0,  @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message,  @v_error_severity,  @v_error_state )

    END  CATCH	


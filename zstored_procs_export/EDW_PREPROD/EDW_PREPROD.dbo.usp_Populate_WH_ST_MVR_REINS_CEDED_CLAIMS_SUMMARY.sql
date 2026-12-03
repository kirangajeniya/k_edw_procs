-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Populate_WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY



CREATE Procedure [dbo].[usp_Populate_WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY] 
	(
		@AsOfDate datetime
	)
AS
/*
*************************************************************************************************
* Database Name: [EDW_PREPROD]
* Procedure Name: dbo.[usp_Populate_WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY]
* Description: Polulates data in the WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY reporting table for specified AS Of Date
* Input Parameters:	@AsOfDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Populate_WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY @AsOfDate = '04/30/2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version		Comments
* -----------------------------------------------------------------------------------------------------------
* 02/15/11	Masha Shtaveman		1.00		Initial Script 
* 04/27/12  Masha Shtaveman					Changes to inlclude Dragon fake reserves
* 12/21/12  Masha Shatveman                 Removed Substring from Group BY; Removed BEGIN TRAN/ Commit TRAN
* 01/09/13  Masha Shtaveman 			    Added Genius Logic, Added column CLAIM_SOURCE
* 07/03/13  Masha Shtaveman                 Handle Procede Ceded Cash Write-Off Transactions
* 10/09/13  Masha Shtaveman                 Added SET ARITHABORT ON    
* 12/12/13  Masha Shtaveman                 OpenBox 
* 03/11/14  Masha Shtaveman                 Added CCY to the JOIN
* 07/28/15  Masha Shtaveman                 Added FINTREATY to the JOIN to avoid Genius duplicates
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
	SET NOCOUNT ON
	SET ARITHABORT ON
	SET ANSI_NULLS ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        
	SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
		        
BEGIN TRY
	
			declare @DateLastMonth datetime
			
			SET @DateLastMonth = ( Select max(d.ASOFDATE) from 
											EDW_PREPROD.[dbo].[WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY] d
											where d.ASOFDATE <  @AsOfDate) 

			TRUNCATE TABLE aw_stg..CEDED_CLAIMS_SUMMARY

			INSERT INTO aw_stg..CEDED_CLAIMS_SUMMARY
			SELECT 
				CLAIMNUMBER = Convert(nvarchar(20),b.CLAIMNUMBER) , 
				CLAIM_SOURCE = Convert(varchar(10),b.CLAIM_SOURCE) , 
				TREATYNAME = Convert(nvarchar(50),b.TREATYNAME), 
				FINTREATY = Convert(nvarchar(15),b.FINTREATY),
				Layer_Num = b.Layer_Num,
				INSUREDNAME = Convert(nvarchar(80),b.INSUREDNAME), 
				POLICY_EFFECTIVE_DATE = b.POLICY_EFFECTIVE_DATE,
				CARRIER = Convert(nvarchar(5),b.CARRIER),
				PRODUCT = Convert(nvarchar(20),b.PRODUCT),
				FINPRODGROUP = Convert(nvarchar(20),b.FINPRODGROUP),
				PLCY_CODE = Convert(nvarchar(384),b.PLCY_NBR),
				POLICY_SUBID = Convert(nvarchar(384),b.POLICY_SUBID), 
				POLICY_NUMBER = Convert(nvarchar(20),b.POLICY_NUMBER), 
				State_Code = Convert(varchar(30),b.State_Code),
				DATE_REPORTED = b.DATE_REPORTED,
				Incident_Date = b.Incident_Date,
				ACCIDENT_YEAR = Convert(nvarchar(384),b.ACCIDENT_YEAR),
				CLAIM_STATUS_DESC = Convert(nvarchar(30),b.CLAIM_STATUS_DESC),
				CCY_CD = Convert(varchar(10),b.CCY_CD), 
				Claim_ID = Convert(nvarchar(384),b.Claim_ID),
				Claimant_ID = Convert(nvarchar(384),b.Claimant_ID)
				,INDEMNITYPAID = b.INDEMNITYPAID
				,INDEMNITYPAID_USD = b.INDEMNITYPAID_USD
				,DEFENSEPAID = b.DEFENSEPAID
				,DEFENSEPAID_USD = b.DEFENSEPAID_USD
				,LAEPAID = b.LAEPAID
				,LAEPAID_USD = b.LAEPAID_USD
				,SUBROGATIONRECEIVED = b.SUBROGATIONRECEIVED
				,SUBROGATIONRECEIVED_USD = b.SUBROGATIONRECEIVED_USD
				,TOTALPAID = b.TOTALPAID
				,TOTALPAID_USD = b.TOTALPAID_USD
				,OutstandingIndemnity = b.OutstandingIndemnity 
				,OutstandingIndemnity_USD = b.OutstandingIndemnity_USD 
				,OutstandingDefense = b.OutstandingDefense 
				,OutstandingDefense_USD = b.OutstandingDefense_USD 
				,OutstandingLAE = b.OutstandingLAE 
				,OutstandingLAE_USD = b.OutstandingLAE_USD
				,TotalOutstanding = b.TotalOutstanding
				,TotalOutstanding_USD = b.TotalOutstanding_USD
				,INDEMNITYINCURRED = b.INDEMNITYINCURRED
				,INDEMNITYINCURRED_USD = b.INDEMNITYINCURRED_USD
				,DEFENSEINCURRED = b.DEFENSEINCURRED
				,DEFENSEINCURRED_USD = b.DEFENSEINCURRED_USD
				,LAEINCURRED = b.LAEINCURRED
				,LAEINCURRED_USD = b.LAEINCURRED_USD
				,TOTALINCURRED = b.TOTALINCURRED
				,TOTALINCURRED_USD = b.TOTALINCURRED_USD
				,ITDINCRDCEDEDLOSS = b.ITDINCRDCEDEDLOSS
				,ITDINCRDCEDEDLOSS_USD = b.ITDINCRDCEDEDLOSS_USD
				,ITDINCRDCEDEDALAE = b.ITDINCRDCEDEDALAE
				,ITDINCRDCEDEDALAE_USD = b.ITDINCRDCEDEDALAE_USD
				,ITDINCRDCEDED = b.ITDINCRDCEDED
				,ITDINCRDCEDED_USD = b.ITDINCRDCEDED_USD
				,ITDPAIDCEDEDLOSS = b.ITDPAIDCEDEDLOSS
				,ITDPAIDCEDEDLOSS_USD = b.ITDPAIDCEDEDLOSS_USD
				,ITDPAIDCEDEDALAE = b.ITDPAIDCEDEDALAE
				,ITDPAIDCEDEDALAE_USD = b.ITDPAIDCEDEDALAE_USD
				,ITDPAIDCEDED = b.ITDPAIDCEDED
				,ITDPAIDCEDED_USD = b.ITDPAIDCEDED_USD
				,ITDOUTSTCEDEDLOSS = b.ITDOUTSTCEDEDLOSS
				,ITDOUTSTCEDEDLOSS_USD = b.ITDOUTSTCEDEDLOSS_USD
				,ITDOUTSTCEDEDALAE = b.ITDOUTSTCEDEDALAE 
				,ITDOUTSTCEDEDALAE_USD = b.ITDOUTSTCEDEDALAE_USD
				,ITDOUTSTCEDED = b.ITDOUTSTCEDED
				,ITDOUTSTCEDED_USD = b.ITDOUTSTCEDED_USD
				,PRDPAIDCEDEDLOSS = b.ITDPAIDCEDEDLOSS - IsNull(c.ITDPAIDCEDEDLOSS, 0)
				,PRDPAIDCEDEDLOSS_USD = b.ITDPAIDCEDEDLOSS_USD - IsNull(c.ITDPAIDCEDEDLOSS_USD, 0)
				,PRDPAIDCEDEDALAE = b.ITDPAIDCEDEDALAE - IsNull(c.ITDPAIDCEDEDALAE, 0)
				,PRDPAIDCEDEDALAE_USD = b.ITDPAIDCEDEDALAE_USD - IsNull(c.ITDPAIDCEDEDALAE_USD, 0)
				,PRDPAIDCEDED = (b.ITDPAIDCEDED - IsNull(c.ITDPAIDCEDED, 0))
				,PRDPAIDCEDED_USD = (b.ITDPAIDCEDED_USD - IsNull(c.ITDPAIDCEDED_USD, 0))
				,CHGOUTSTCEDEDLOSS = b.ITDOUTSTCEDEDLOSS - IsNull(c.ITDOUTSTCEDEDLOSS, 0) 
				,CHGOUTSTCEDEDLOSS_USD = b.ITDOUTSTCEDEDLOSS_USD - IsNull(c.ITDOUTSTCEDEDLOSS_USD, 0) 
				,CHGOUTSTCEDEDALAE= b.ITDOUTSTCEDEDALAE - IsNull(c.ITDOUTSTCEDEDALAE, 0) 
				,CHGOUTSTCEDEDALAE_USD = b.ITDOUTSTCEDEDALAE_USD - IsNull(c.ITDOUTSTCEDEDALAE_USD, 0) 
				,CHGOUTSTCEDED= ( b.ITDOUTSTCEDEDLOSS - IsNull(c.ITDOUTSTCEDEDLOSS, 0)) +  (b.ITDOUTSTCEDEDALAE - IsNull(c.ITDOUTSTCEDEDALAE, 0) ) 
				,CHGOUTSTCEDED_USD= ( b.ITDOUTSTCEDEDLOSS_USD - IsNull(c.ITDOUTSTCEDEDLOSS_USD, 0)) +  (b.ITDOUTSTCEDEDALAE_USD - IsNull(c.ITDOUTSTCEDEDALAE_USD, 0) ) 
				,AsOfDate = @AsOfDate
			FROM	
			(
			SELECT 
				Claim_Direct.CLAIMNUMBER, 
				Claim_Direct.CLAIM_SOURCE,
				TREATYNAME = Claim_Ceded.CEDED_MASTER_POLICY, 
				Claim_Ceded.FINTREATY , 
				Claim_Ceded.Layer_Num,
				Claim_Direct.INSUREDNAME, 
				POLICY_EFFECTIVE_DATE = Claim_Direct.Policy_EffectiveDate,
				Claim_Direct.CARRIER,
				Claim_Direct.PRODUCT,
				Claim_Direct.FINPRODGROUP,
				Claim_Direct.PLCY_NBR,
				Claim_Direct.POLICY_SUBID, 
				Claim_Direct.POLICY_NUMBER, 
				Claim_Direct.State_Code,
				Claim_Direct.DATE_REPORTED,
				Claim_Direct.Incident_Date ,
				Claim_Direct.ACCIDENT_YEAR,
				Claim_Direct.CLAIM_STATUS_DESC,
				Claim_Direct.CCY_CD
				,Claim_Direct.CLAIM_ID
				,Claim_Direct.CLAIMANT_ID
				,Claim_Direct.INDEMNITYPAID 
				,Claim_Direct.INDEMNITYPAID_USD
				,Claim_Direct.DEFENSEPAID 
				,Claim_Direct.DEFENSEPAID_USD
				,Claim_Direct.LAEPAID 
				,Claim_Direct.LAEPAID_USD
				,Claim_Direct.SUBROGATIONRECEIVED 
				,Claim_Direct.SUBROGATIONRECEIVED_USD 
				,TOTALPAID = Claim_Direct.INDEMNITYPAID+ Claim_Direct.DEFENSEPAID+ Claim_Direct.LAEPAID+Claim_Direct.SUBROGATIONRECEIVED*(-1) 
				,TOTALPAID_USD = Claim_Direct.INDEMNITYPAID_USD+ Claim_Direct.DEFENSEPAID_USD+ Claim_Direct.LAEPAID_USD+Claim_Direct.SUBROGATIONRECEIVED_USD*(-1) 
				,OutstandingIndemnity = Claim_Direct.IndemnityIncurred-Claim_Direct.IndemnityPaid  
				,OutstandingIndemnity_USD = Claim_Direct.INDEMNITYINCURRED_USD-Claim_Direct.INDEMNITYPAID_USD  
				,OutstandingDefense = Claim_Direct.DefenseIncurred-Claim_Direct.DefensePaid 
				,OutstandingDefense_USD = Claim_Direct.DEFENSEINCURRED_USD-Claim_Direct.DEFENSEPAID_USD 
				,OutstandingLAE = Claim_Direct.LAEIncurred-Claim_Direct.LAEpaid 
				,OutstandingLAE_USD = Claim_Direct.LAEINCURRED_USD-Claim_Direct.LAEPAID_USD 
				,TotalOutstanding = Claim_Direct.IndemnityIncurred-Claim_Direct.IndemnityPaid+Claim_Direct.DefenseIncurred-Claim_Direct.DefensePaid+Claim_Direct.LAEIncurred-Claim_Direct.LAEpaid
				,TotalOutstanding_USD = Claim_Direct.INDEMNITYINCURRED_USD-Claim_Direct.INDEMNITYPAID_USD+Claim_Direct.DEFENSEINCURRED_USD-Claim_Direct.DEFENSEPAID_USD+Claim_Direct.LAEINCURRED_USD-Claim_Direct.LAEPAID_USD
				,Claim_Direct.INDEMNITYINCURRED
				,Claim_Direct.INDEMNITYINCURRED_USD  
				,Claim_Direct.DEFENSEINCURRED 
				,Claim_Direct.DEFENSEINCURRED_USD 
				,Claim_Direct.LAEINCURRED 
				,Claim_Direct.LAEINCURRED_USD 
				,TOTALINCURRED = Claim_Direct.INDEMNITYINCURRED + Claim_Direct.DEFENSEINCURRED + Claim_Direct.LAEINCURRED+ Claim_Direct.SUBROGATIONRECEIVED*(-1) 
				,TOTALINCURRED_USD = Claim_Direct.INDEMNITYINCURRED_USD + Claim_Direct.DEFENSEINCURRED_USD + Claim_Direct.LAEINCURRED_USD+ Claim_Direct.SUBROGATIONRECEIVED_USD*(-1) 

				,Claim_Ceded.ITDINCRDCEDEDLOSS + Claim_Ceded.ITDPAIDCEDEDLOSS as ITDINCRDCEDEDLOSS
				,Claim_Ceded.ITDINCRDCEDEDLOSS_USD + Claim_Ceded.ITDPAIDCEDEDLOSS_USD as ITDINCRDCEDEDLOSS_USD
				,Claim_Ceded.ITDINCRDCEDEDALAE + Claim_Ceded.ITDPAIDCEDEDALAE  as ITDINCRDCEDEDALAE
				,Claim_Ceded.ITDINCRDCEDEDALAE_USD + Claim_Ceded.ITDPAIDCEDEDALAE_USD  as ITDINCRDCEDEDALAE_USD
				,ITDINCRDCEDED = Claim_Ceded.ITDINCRDCEDEDLOSS + Claim_Ceded.ITDINCRDCEDEDALAE + Claim_Ceded.ITDPAIDCEDEDLOSS + Claim_Ceded.ITDPAIDCEDEDALAE 
				,ITDINCRDCEDED_USD = Claim_Ceded.ITDINCRDCEDEDLOSS_USD + Claim_Ceded.ITDINCRDCEDEDALAE_USD + Claim_Ceded.ITDPAIDCEDEDLOSS_USD + Claim_Ceded.ITDPAIDCEDEDALAE_USD

				,Claim_Ceded.ITDPAIDCEDEDLOSS 
				,Claim_Ceded.ITDPAIDCEDEDLOSS_USD
				,Claim_Ceded.ITDPAIDCEDEDALAE
				,Claim_Ceded.ITDPAIDCEDEDALAE_USD
				,ITDPAIDCEDED = Claim_Ceded.ITDPAIDCEDEDLOSS + Claim_Ceded.ITDPAIDCEDEDALAE                 
				,ITDPAIDCEDED_USD = Claim_Ceded.ITDPAIDCEDEDLOSS_USD + Claim_Ceded.ITDPAIDCEDEDALAE_USD                 

				,ITDOUTSTCEDEDLOSS = Claim_Ceded.ITDINCRDCEDEDLOSS  --- Claim_Ceded.ITDPAIDCEDEDLOSS 
				,ITDOUTSTCEDEDLOSS_USD = Claim_Ceded.ITDINCRDCEDEDLOSS_USD -- - Claim_Ceded.ITDPAIDCEDEDLOSS_USD 
				,ITDOUTSTCEDEDALAE = Claim_Ceded.ITDINCRDCEDEDALAE --- Claim_Ceded.ITDPAIDCEDEDALAE 
				,ITDOUTSTCEDEDALAE_USD = Claim_Ceded.ITDINCRDCEDEDALAE_USD --- Claim_Ceded.ITDPAIDCEDEDALAE_USD 
				,ITDOUTSTCEDED = ( Claim_Ceded.ITDINCRDCEDEDLOSS  + Claim_Ceded.ITDINCRDCEDEDALAE)-- - ( Claim_Ceded.ITDPAIDCEDEDLOSS + Claim_Ceded.ITDPAIDCEDEDALAE) 
				,ITDOUTSTCEDED_USD = ( Claim_Ceded.ITDINCRDCEDEDLOSS_USD  + Claim_Ceded.ITDINCRDCEDEDALAE_USD)-- - ( Claim_Ceded.ITDPAIDCEDEDLOSS_USD + Claim_Ceded.ITDPAIDCEDEDALAE_USD) 
			FROM 
			--DIRECT TRANSCTIONS
			(  
				SELECT
					DIRECT.CLAIMNUMBER,
					DIRECT.CLAIM_SOURCE, 
					DIRECT.INSUREDNAME, 
					DIRECT.Policy_EffectiveDate,
					DIRECT.CARRIER,
					DIRECT.PRODUCT,
					DIRECT.FINPRODGROUP,
					DIRECT.PLCY_NBR,
					DIRECT.POLICY_SUBID, 
					DIRECT.POLICY_NUMBER, 
					DIRECT.State_Code,
					DIRECT.DATE_REPORTED,
					DIRECT.Incident_Date ,
					DIRECT.ACCIDENT_YEAR,
					DIRECT.CLAIM_STATUS_DESC,
					DIRECT.CCY_CD
					,CLAIM_ID=IsNull(DIRECT.CLAIM_ID, '')
					,CLAIMANT_ID = IsNull(DIRECT.CLAIMANT_ID, '')
					,INDEMNITYPAID = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount ELSE 0 END ELSE 0 END )
					,INDEMNITYPAID_USD = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
					,DEFENSEPAID = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'DEF' THEN TranAmount ELSE 0 END ELSE 0 END )
					,DEFENSEPAID_USD = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'DEF' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
					,LAEPAID = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount ELSE 0 END ELSE 0 END )
					,LAEPAID_USD = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
					,SUBROGATIONRECEIVED =sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'SUB' THEN TranAmount*(-1) ELSE 0 END ELSE 0 END )
					,SUBROGATIONRECEIVED_USD =sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'SUB' THEN TranAmount_USD*(-1) ELSE 0 END ELSE 0 END )
					,INDEMNITYINCURRED  =  sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount ELSE 0 END ELSE 0 END )
					,INDEMNITYINCURRED_USD  =  sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
					,DEFENSEINCURRED  = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'DEF' THEN TranAmount ELSE 0 END ELSE 0 END )
					,DEFENSEINCURRED_USD  = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'DEF' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
					,LAEINCURRED = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount ELSE 0 END ELSE 0 END )
					,LAEINCURRED_USD = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
				FROM 					
				( 
				--DIRECT DARWIN
				Select   'DIRECT' as Type
							,MCE.CLM_MSTR_REF as  CLAIMNUMBER
							,MCE.CLAIM_SOURCE as CLAIM_SOURCE
							,MPD.ASSRD_NAME as INSUREDNAME
							,MPD.INCEPT__1 as Policy_EffectiveDate
							,MPD.INSRD_CD as  CARRIER
							,MPD.PROD_CD as PRODUCT
							,RDC.FINPRODGROUP  as FINPRODGROUP
							,MPD.PLCY_NBR
							,SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) POLICY_NUMBER
							,SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) POLICY_SUBID
							,MPD.RISK_LOC_ST_CD  as State_Code
							,MCE.ACCIDENT_DATE DATE_REPORTED
							,MCE.EVNT_DT INCIDENT_DATE
							,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
									,CASE 
										WHEN MCE.CLM_STATUS_CD = 1 THEN 'OPEN'
										WHEN MCE.CLM_STATUS_CD = 2 THEN 'REOPEN'
										WHEN MCE.CLM_STATUS_CD = 4 THEN 'CLOSE'
									END CLAIM_STATUS_DESC
									,Case
											  When RDC.CLM_TXN_HDR Like 'DCP%' Then 'Paid'
											  When RDC.CLM_TXN_HDR Like 'DCR%' Then 'Reserve'
									 END Tran_Type
									,CASE
										When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
										Else ACT2.CLM_MVMT_TYP2_CD
									END Derived_Transaction_Code
									,ACT2.CLM_MVMT_TYP2_CD
									,ORGCUR.ORIG_CURR_CD as CCY_CD
									,VECM.CLAIM_ID as CLAIM_ID
									,VECM.CLAIMANT_ID as CLAIMANT_ID
									,sum(RDC.TRN_AMT ) TranAmount
									,sum(RDC.TRAN_AMT_USD )TranAmount_USD
									
									From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
										Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
											   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
										Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
											   on RDC.CLM_SECT_OID = MCE.BE_ID
										Left Outer Join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER VECM
		   									   on VECM.CLAIMNO = MCE.CLM_MSTR_REF collate SQL_Latin1_General_CP1_CI_AS
	 									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
											   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
										Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
											   on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
										Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
															on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Where 
										ACT2.END_DATE = '12/31/9999' 
										And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
										And MCE.CLM_MSTR_REF <> '-9999'
										And MCE.CLM_SECT <> '$NOOID'
										And MCE.CLAIM_SOURCE = 'iVOS'
										And RDC.CLM_TXN_HDR  not Like 'DCRA%'  -- Removes FAKE TRANSACTIONS TO EMULATE GENIUS RESERVE ACTIVITY WITH iVOS PAYMENTS
										and RDC.CLM_TXN_HDR  not Like 'DCRRI%' -- Removes CLAIM CEDED RESERVES which are not required into Procede
										and RDC.CLM_TXN_HDR not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
										and RDC.CLM_TXN_HDR  not Like 'DCPRR%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
										and RDC.CLM_TXN_HDR  not Like 'PROCEDE%' --Removes Procede Ceded Transactions
										and RDC.CLM_TXN_HDR  not Like 'WO-PROCEDE%' --Removes Procede Ceded Cash Write-Off Transactions
										AND MPD.PLCY_NBR NOT like 'CLM-%' -- exclude fake policies
										And MTT.K2PERIOD_oF_TIME<= @AsOfDate
									
										
					group by
						MCE.CLM_MSTR_REF 
						,MCE.CLAIM_SOURCE 
						,MPD.ASSRD_NAME 
						,MPD.INCEPT__1 
						,MPD.INSRD_CD 
						,MPD.PROD_CD
						,RDC.FINPRODGROUP  
						,MPD.PLCY_NBR
						--,SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) 
						,SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) 
						,MPD.RISK_LOC_ST_CD 
						,MCE.ACCIDENT_DATE 
						,MCE.EVNT_DT
						,YEAR(MCE.ACCIDENT_DATE) 
						,CASE 
							WHEN MCE.CLM_STATUS_CD = 1 THEN 'OPEN'
							WHEN MCE.CLM_STATUS_CD = 2 THEN 'REOPEN'
							WHEN MCE.CLM_STATUS_CD = 4 THEN 'CLOSE'
						END 
						,Case
							When RDC.CLM_TXN_HDR Like 'DCP%' Then 'Paid'
							When RDC.CLM_TXN_HDR Like 'DCR%' Then 'Reserve'
						END 
						,CASE
							When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
							Else ACT2.CLM_MVMT_TYP2_CD
						END 
						,ACT2.CLM_MVMT_TYP2_CD
						,ORGCUR.ORIG_CURR_CD 
						,VECM.CLAIM_ID 
						,VECM.CLAIMANT_ID 
				UNION
				--GENIUS DIRECT
				Select   'DIRECT' as Type
							,MCE.CLM_MSTR_REF as  CLAIMNUMBER
							,MCE.CLAIM_SOURCE as CLAIM_SOURCE
							,MPD.ASSRD_NAME as INSUREDNAME
							,MPD.INCEPT__1 as Policy_EffectiveDate
							,MPD.INSRD_CD as  CARRIER
							,MPD.PROD_CD as PRODUCT
							,RDC.FINPRODGROUP  as FINPRODGROUP
							,MPD.PLCY_NBR
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END POLICY_NUMBER
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END POLICY_SUBID
							,MPD.RISK_LOC_ST_CD as State_Code
							,MCE.ACCIDENT_DATE DATE_REPORTED
							,MCE.EVNT_DT INCIDENT_DATE
							,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
									,CASE 
										WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
										WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
										WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
									END CLAIM_STATUS_DESC
									,Case
											When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
											When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
										END as Tran_Type 
									,CASE
										When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
										Else ACT2.CLM_MVMT_TYP2_CD
									END Derived_Transaction_Code
									,ACT2.CLM_MVMT_TYP2_CD
									,ORGCUR.ORIG_CURR_CD as CCY_CD
									,NULL as CLAIM_ID
									,NULL as CLAIMANT_ID
									,sum(RDC.TRN_AMT ) TranAmount
									,sum(RDC.TRAN_AMT_USD )TranAmount_USD
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				    Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
						on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
				    Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				        on RDC.CLM_SECT_OID = MCE.BE_ID
				    Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
				        on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
				    Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
				        on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
				    Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
				        on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
				               Where 
				                                ACT2.END_DATE = '12/31/9999' 
				                                And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							                                And MCE.CLM_MSTR_REF <> '-9999'
			                                And MCE.CLM_SECT <> '$NOOID'
			                                And MCE.CLAIM_SOURCE = 'GENIUS'
			                                And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
											And MTT.K2PERIOD_oF_TIME<= @AsOfDate
											--And MCE.CLM_MSTR_REF = 'P005335/002-001'
																
					
					group by
						MCE.CLM_MSTR_REF  
						,MCE.CLAIM_SOURCE  
						,MPD.ASSRD_NAME  
						,MPD.INCEPT__1  
						,MPD.INSRD_CD   
						,MPD.PROD_CD  
						,RDC.FINPRODGROUP   
						,MPD.PLCY_NBR
						--,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END 
						--,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END 
						,MPD.RISK_LOC_ST_CD 
						,MCE.ACCIDENT_DATE 
						,MCE.EVNT_DT 
						,YEAR(MCE.ACCIDENT_DATE) 
						,CASE 
							WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
							WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
							WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
						END 
						,Case
							When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
							When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
						END  
						,CASE
							When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
							Else ACT2.CLM_MVMT_TYP2_CD
						END 
						,ACT2.CLM_MVMT_TYP2_CD
						,ORGCUR.ORIG_CURR_CD 
						
			--OPENBOX DIRECT
					--OpenBox Direct Paids	
					UNION
					SELECT   'DIRECT' as Type
							,MCE.CLM_MSTR_REF as  CLAIMNUMBER
							,MCE.CLAIM_SOURCE as CLAIM_SOURCE
							,MPD.ASSRD_NAME as INSUREDNAME
							,MPD.INCEPT__1 as Policy_EffectiveDate
							,MPD.INSRD_CD as  CARRIER
							,MPD.PROD_CD as PRODUCT
							,RDC.FINPRODGROUP  as FINPRODGROUP
							,MPD.PLCY_NBR
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END POLICY_NUMBER
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END POLICY_SUBID
							,MPD.RISK_LOC_ST_CD as State_Code
							,MCE.ACCIDENT_DATE DATE_REPORTED
							,MCE.EVNT_DT INCIDENT_DATE
							,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
							,CASE 
								WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
								WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
								WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
							END CLAIM_STATUS_DESC
							,'Paid' as Tran_Type
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
								Else ACT2.CLM_MVMT_TYP2_CD
							END Derived_Transaction_Code
							,ACT2.CLM_MVMT_TYP2_CD
							,ORGCUR.ORIG_CURR_CD as CCY_CD
							,NULL as CLAIM_ID
							,NULL as CLAIMANT_ID
							,sum(RDC.TRN_AMT ) TranAmount
							,sum(RDC.TRAN_AMT_USD )TranAmount_USD
							
						From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
								on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
								on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
							Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
								on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
								on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
						Where 
							ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And MCE.CLAIM_SOURCE = 'OPENBOX'
							And ( isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_PD_USD,0) <> 0 )
							And MTT.K2PERIOD_oF_TIME<= @AsOfDate
					
						group by
							MCE.CLM_MSTR_REF  
							,MCE.CLAIM_SOURCE  
							,MPD.ASSRD_NAME  
							,MPD.INCEPT__1  
							,MPD.INSRD_CD   
							,MPD.PROD_CD  
							,RDC.FINPRODGROUP   
							,MPD.PLCY_NBR
							,MPD.RISK_LOC_ST_CD 
							,MCE.ACCIDENT_DATE 
							,MCE.EVNT_DT 
							,YEAR(MCE.ACCIDENT_DATE) 
							,CASE 
								WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
								WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
								WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
							END  
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
								Else ACT2.CLM_MVMT_TYP2_CD
							END 
							,ACT2.CLM_MVMT_TYP2_CD
							,ORGCUR.ORIG_CURR_CD
					
					--OPENBOX Direct Reserves
						UNION
					
						SELECT   'DIRECT' as Type
							,MCE.CLM_MSTR_REF as  CLAIMNUMBER
							,MCE.CLAIM_SOURCE as CLAIM_SOURCE
							,MPD.ASSRD_NAME as INSUREDNAME
							,MPD.INCEPT__1 as Policy_EffectiveDate
							,MPD.INSRD_CD as  CARRIER
							,MPD.PROD_CD as PRODUCT
							,RDC.FINPRODGROUP  as FINPRODGROUP
							,MPD.PLCY_NBR
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END POLICY_NUMBER
							,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END POLICY_SUBID
							,MPD.RISK_LOC_ST_CD as State_Code
							,MCE.ACCIDENT_DATE DATE_REPORTED
							,MCE.EVNT_DT INCIDENT_DATE
							,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
							,CASE 
								WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
								WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
								WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
							END CLAIM_STATUS_DESC
							,'Reserve' as Tran_Type
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
								Else ACT2.CLM_MVMT_TYP2_CD
							END Derived_Transaction_Code
							,ACT2.CLM_MVMT_TYP2_CD
							,ORGCUR.ORIG_CURR_CD as CCY_CD
							,NULL as CLAIM_ID
							,NULL as CLAIMANT_ID
							,sum(RDC.TRN_AMT ) TranAmount
							,sum(RDC.TRAN_AMT_USD )TranAmount_USD
							
						From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
								on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
								on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
							Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
								on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
								on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
						
						Where 
							ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And MCE.CLAIM_SOURCE = 'OPENBOX'
							And ( isNull(RDC.CLM_RES_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_USD,0) <> 0)
							And MTT.K2PERIOD_oF_TIME<= @AsOfDate
						group by
							MCE.CLM_MSTR_REF  
							,MCE.CLAIM_SOURCE  
							,MPD.ASSRD_NAME  
							,MPD.INCEPT__1  
							,MPD.INSRD_CD   
							,MPD.PROD_CD  
							,RDC.FINPRODGROUP   
							,MPD.PLCY_NBR
							,MPD.RISK_LOC_ST_CD 
							,MCE.ACCIDENT_DATE 
							,MCE.EVNT_DT 
							,YEAR(MCE.ACCIDENT_DATE) 
							,CASE 
								WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
								WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
								WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
							END  
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
								Else ACT2.CLM_MVMT_TYP2_CD
							END 
							,ACT2.CLM_MVMT_TYP2_CD
							,ORGCUR.ORIG_CURR_CD
			 ) DIRECT
			 GROUP BY 
				DIRECT.CLAIMNUMBER, 
				DIRECT.CLAIM_SOURCE,
				DIRECT.INSUREDNAME, 
				DIRECT.Policy_EffectiveDate,
				DIRECT.CARRIER,
				DIRECT.PRODUCT,
				DIRECT.FINPRODGROUP,
				DIRECT.PLCY_NBR,
				DIRECT.POLICY_SUBID, 
				DIRECT.POLICY_NUMBER, 
				DIRECT.State_Code,
				DIRECT.DATE_REPORTED,
				DIRECT.Incident_Date ,
				DIRECT.ACCIDENT_YEAR,
				DIRECT.CLAIM_STATUS_DESC,
				DIRECT.CCY_CD
				,IsNull(DIRECT.CLAIM_ID, '')
				,IsNull(DIRECT.CLAIMANT_ID, '')
			 ) Claim_Direct
			 JOIN 
			 
			 --CEDED TRANSACTIONS 
			( 
				SELECT 
				CEDED.CLAIMNUMBER, 
				CEDED.CLAIM_SOURCE,
				CEDED.CEDED_MASTER_POLICY, 
				CEDED.FINTREATY , 
				CEDED.Layer_Num,
				CEDED.INSUREDNAME, 
				CEDED.Policy_EffectiveDate,
				CEDED.CARRIER,
				CEDED.PRODUCT,
				CEDED.FINPRODGROUP,
				CEDED.PLCY_NBR,
				CEDED.POLICY_SUBID, 
				CEDED.POLICY_NUMBER, 
				CEDED.State_Code,
				CEDED.DATE_REPORTED,
				CEDED.Incident_Date ,
				CEDED.ACCIDENT_YEAR,
				CEDED.CLAIM_STATUS_DESC,
				CEDED.CCY_CD
				,ITDINCRDCEDEDLOSS = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount ELSE 0 END ELSE 0 END )
				,ITDINCRDCEDEDALAE  = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount ELSE 0 END ELSE 0 END )
				,ITDPAIDCEDEDLOSS = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount ELSE 0 END ELSE 0 END )
				,ITDPAIDCEDEDALAE = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount ELSE 0 END ELSE 0 END )
				,ITDINCRDCEDEDLOSS_USD = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
				,ITDINCRDCEDEDALAE_USD  = sum(CASE Tran_Type WHEN 'Reserve' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
				,ITDPAIDCEDEDLOSS_USD = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'IND' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
				,ITDPAIDCEDEDALAE_USD = sum(CASE Tran_Type WHEN 'Paid' THEN CASE Derived_Transaction_Code WHEN 'ALA' THEN TranAmount_USD ELSE 0 END ELSE 0 END )
			FROM 
			(
				--CEDED DARWIN
				Select   'CEDED' as Type
						,MCE.CLM_MSTR_REF as  CLAIMNUMBER
						,MCE.CLAIM_SOURCE as CLAIM_SOURCE
						,MPRI.PLCY_NAME as CEDED_MASTER_POLICY
						,LT.FINTREATY as FINTREATY
						,RIGHT(MPRI.PLCY_CD,1) as Layer_Num
						,MPD.ASSRD_NAME as INSUREDNAME
						,MPD.INCEPT__1 as Policy_EffectiveDate
						,MPD.INSRD_CD as  CARRIER
						,MPD.PROD_CD as PRODUCT
						,RDC.FINPRODGROUP  as FINPRODGROUP
						,MPD.PLCY_NBR AS PLCY_NBR
						,SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) POLICY_NUMBER
						,SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) POLICY_SUBID
						,MPD.RISK_LOC_ST_CD as State_Code
						,MCE.ACCIDENT_DATE DATE_REPORTED
						,MCE.EVNT_DT INCIDENT_DATE
						,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
						,CASE 
							WHEN MCE.CLM_STATUS_CD = 1 THEN 'OPEN'
							WHEN MCE.CLM_STATUS_CD = 2 THEN 'REOPEN'
							WHEN MCE.CLM_STATUS_CD = 4 THEN 'CLOSE'
						END CLAIM_STATUS_DESC
						,Case
							When RDC.CLM_TXN_HDR Like 'DCRRI%' Then 'Reserve'
							When RDC.CLM_TXN_HDR Like 'DCPRI%' Then 'Paid'
							When RDC.CLM_TXN_HDR Like 'DCPRR%' Then 'Reserve'
							When RDC.CLM_TXN_HDR Like 'PROCEDE-RIP%' Then 'Paid'
							When RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%' Then 'Reserve'
						 END Tran_Type
						,CASE
							When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
							Else ACT2.CLM_MVMT_TYP2_CD
						END Derived_Transaction_Code
						,ACT2.CLM_MVMT_TYP2_CD
						,ORGCUR.ORIG_CURR_CD as CCY_CD
						,sum(RDC.TRN_AMT ) TranAmount
						,sum(RDC.TRAN_AMT_USD )TranAmount_USD
						
						From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
							   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Inner Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
							   on RDC.CLM_SECT_OID = MCE.BE_ID
						Inner Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
							   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						Inner Join  EDW_PREPROD.dbo.MAP_TIME MTT
							   on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
						Inner Join EDW_PREPROD.dbo.MAP_POLICY_RI MPRI
								on MPRI.BE_ID = RDC.CEDED_MSTR_PLCY_OID
						Inner Join EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY LT 
								ON MPRI.PLCY_NBR =  LT.EDW_CededPolicyNumber
						Inner Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
											on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
						Where 
							ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And MCE.CLAIM_SOURCE = 'iVOS'
							--And  ( RDC.CLM_TXN_HDR  Like 'DCRRI%' -- Dragon CLAIM CEDED RESERVES which are not required into Procede
							--	or RDC.CLM_TXN_HDR  Like 'DCPRI%'-- Dragon CLAIM CEDED PAYMENTS which are not required into Procede
							--	or RDC.CLM_TXN_HDR  Like 'PROCEDE%') --Procede Ceded Transactions
							And MTT.K2PERIOD_oF_TIME<= @AsOfDate
						group by
							MCE.CLM_MSTR_REF 
							,MCE.CLAIM_SOURCE 
							,MPRI.PLCY_NAME 
							,MPRI.PLCY_NBR
							,MPRI.PLCY_CD
							,LT.FINTREATY
							,MPD.ASSRD_NAME 
							,MPD.INCEPT__1 
							,MPD.INSRD_CD 
							,MPD.PROD_CD
							,RDC.FINPRODGROUP
							,MPD.PLCY_NBR
							--,SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) 
							,SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) 
							,MPD.RISK_LOC_ST_CD 
							,MCE.ACCIDENT_DATE 
							,MCE.EVNT_DT
							,YEAR(MCE.ACCIDENT_DATE) 
							,CASE 
								WHEN MCE.CLM_STATUS_CD = 1 THEN 'OPEN'
								WHEN MCE.CLM_STATUS_CD = 2 THEN 'REOPEN'
								WHEN MCE.CLM_STATUS_CD = 4 THEN 'CLOSE'
							END 
							,Case
								When RDC.CLM_TXN_HDR Like 'DCRRI%' Then 'Reserve'
								When RDC.CLM_TXN_HDR Like 'DCPRI%' Then 'Paid'
								When RDC.CLM_TXN_HDR Like 'DCPRR%' Then 'Reserve'
								When RDC.CLM_TXN_HDR Like 'PROCEDE-RIP%' Then 'Paid'
								When RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%' Then 'Reserve'
							 END 
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
								Else ACT2.CLM_MVMT_TYP2_CD
							 END 
							,ACT2.CLM_MVMT_TYP2_CD
							,ORGCUR.ORIG_CURR_CD 
				UNION
				--CEDED GENIUS
				Select   'CEDED' as Type
						,MCE.CLM_MSTR_REF as  CLAIMNUMBER
						,MCE.CLAIM_SOURCE as CLAIM_SOURCE
						,MPRI.PLCY_NAME as CEDED_MASTER_POLICY
						,MPRI.PLCY_NBR as FINTREATY
						,RIGHT(MPRI.PLCY_CD,1) as Layer_Num
						,MPD.ASSRD_NAME as INSUREDNAME
						,MPD.INCEPT__1 as Policy_EffectiveDate
						,MPD.INSRD_CD as  CARRIER
						,MPD.PROD_CD as PRODUCT
						,RDC.FINPRODGROUP  as FINPRODGROUP
						,MPD.PLCY_NBR as PLCY_NBR
						,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END POLICY_NUMBER
						,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END POLICY_SUBID
									,MPD.RISK_LOC_ST_CD as State_Code
									,MCE.ACCIDENT_DATE DATE_REPORTED
									,MCE.EVNT_DT INCIDENT_DATE
									,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
									,CASE 
										WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
										WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
										WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
									END CLAIM_STATUS_DESC
									,Case
										When RDC.CLM_PD_RI_ORIG <> 0 and RDC.CLM_RES_RI_ORIG  = 0  Then 'Paid'
										When RDC.CLM_RES_RI_ORIG  <> 0 and RDC.CLM_PD_RI_ORIG = 0 Then 'Reserve'
									End  Tran_Type
									,CASE
										When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
										Else ACT2.CLM_MVMT_TYP2_CD
									END Derived_Transaction_Code
									,ACT2.CLM_MVMT_TYP2_CD
									,ORGCUR.ORIG_CURR_CD as CCY_CD
									,sum(RDC.TRN_AMT ) TranAmount
									, sum(RDC.TRAN_AMT_USD )TranAmount_USD
							From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
										Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
											   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
										Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
											   on RDC.CLM_SECT_OID = MCE.BE_ID
										Left OUter Join EDW_PREPROD.dbo.MAP_POLICY_RI MPRI
												on MPRI.BE_ID = RDC.CEDED_MSTR_PLCY_OID						      
										Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
											   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
										Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
															on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
										Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
											   on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
										Left Outer Join EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 
											   on RDC.CLAIM_MVMT_TYPE_2_OID=MVT2.BE_ID AND MVT2.END_DATE='12/31/9999'
									Where 
												ACT2.END_DATE = '12/31/9999' 
												And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
												And MCE.CLM_MSTR_REF <> '-9999'
												And MCE.CLM_SECT <> '$NOOID'
												And MCE.CLAIM_SOURCE = 'GENIUS'
												And (isNull(RDC.CLM_PD_RI_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_RI_ORIG,0) <> 0)
												And (isNull(RDC.CLM_PD_RI_USD,0) <> 0 OR isNull(RDC.CLM_RES_RI_USD,0) <> 0)
												AND ( RDC.CLM_TXN_HDR  Like 'PROCEDE%' --only Procede ceded transactions
												OR RDC.CLM_TXN_HDR  Like 'WO-PROCEDE%')  --include Procede Ceded Cash Write-Off Transactions
												--AND MTT.K2PERIOD_OF_TIME >= '01-Jan-2009' And MTT.K2PERIOD_OF_TIME < '01-Jan-2010'
												And MTT.K2PERIOD_OF_TIME < @AsOfDate
												--and  MCE.CLM_MSTR_REF = 'P005335/002-001'
											
				group by
					MCE.CLM_MSTR_REF 
					,MCE.CLAIM_SOURCE
					,MPRI.PLCY_NAME 
					,MPRI.PLCY_NBR
					,MPRI.PLCY_CD
					,MPD.ASSRD_NAME 
					,MPD.INCEPT__1 
					,MPD.INSRD_CD 
					,MPD.PROD_CD
					,RDC.FINPRODGROUP
					,MPD.PLCY_NBR
					,MPD.RISK_LOC_ST_CD 
					,MCE.ACCIDENT_DATE 
					,MCE.EVNT_DT 
					,YEAR(MCE.ACCIDENT_DATE) 
					,CASE 
						WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
						WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
						WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
					END 
					,Case
						When RDC.CLM_PD_RI_ORIG <> 0 and RDC.CLM_RES_RI_ORIG  = 0  Then 'Paid'
						When RDC.CLM_RES_RI_ORIG  <> 0 and RDC.CLM_PD_RI_ORIG = 0 Then 'Reserve'
					End 
					,CASE
						When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
						Else ACT2.CLM_MVMT_TYP2_CD
					END 
					,ACT2.CLM_MVMT_TYP2_CD
					,ORGCUR.ORIG_CURR_CD 
					
				--OPENBOX CEDED
				UNION
					Select   'CEDED' as Type
						,MCE.CLM_MSTR_REF as  CLAIMNUMBER
						,MCE.CLAIM_SOURCE as CLAIM_SOURCE
						,MPRI.PLCY_NAME as CEDED_MASTER_POLICY
						,MPRI.PLCY_NBR as FINTREATY
						,RIGHT(MPRI.PLCY_CD,1) as Layer_Num
						,MPD.ASSRD_NAME as INSUREDNAME
						,MPD.INCEPT__1 as Policy_EffectiveDate
						,MPD.INSRD_CD as  CARRIER
						,MPD.PROD_CD as PRODUCT
						,RDC.FINPRODGROUP  as FINPRODGROUP
						,MPD.PLCY_NBR as PLCY_NBR
						,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN MPD.PLCY_NBR ELSE SubString(MPD.PLCY_NBR,1,CharIndex('/',MPD.PLCY_NBR)-1) END POLICY_NUMBER
						,CASE CharIndex('/',MPD.PLCY_NBR) WHEN 0 THEN NULL ELSE SubString(MPD.PLCY_NBR,CharIndex('/',MPD.PLCY_NBR)+1,lEN(MPD.PLCY_NBR)) END POLICY_SUBID
						,MPD.RISK_LOC_ST_CD as State_Code
						,MCE.ACCIDENT_DATE DATE_REPORTED
						,MCE.EVNT_DT INCIDENT_DATE
						,YEAR(MCE.ACCIDENT_DATE) ACCIDENT_YEAR
						,CASE 
							WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
							WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
							WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
						END CLAIM_STATUS_DESC
						,Case
							When RDC.CLM_PD_RI_ORIG <> 0 and RDC.CLM_RES_RI_ORIG  = 0  Then 'Paid'
							When RDC.CLM_RES_RI_ORIG  <> 0 and RDC.CLM_PD_RI_ORIG = 0 Then 'Reserve'
						End  Tran_Type
						,CASE
							When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
							Else ACT2.CLM_MVMT_TYP2_CD
						END Derived_Transaction_Code
						,ACT2.CLM_MVMT_TYP2_CD
						,ORGCUR.ORIG_CURR_CD as CCY_CD
						,sum(RDC.TRN_AMT ) TranAmount
						, sum(RDC.TRAN_AMT_USD )TranAmount_USD
								
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE
							on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
							on RDC.CLM_SECT_OID = MCE.BE_ID
						Left OUter Join EDW_PREPROD.dbo.MAP_POLICY_RI MPRI
							on MPRI.BE_ID = RDC.CEDED_MSTR_PLCY_OID						      
						Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
							on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
							on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
						Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT
							on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 
							on RDC.CLAIM_MVMT_TYPE_2_OID=MVT2.BE_ID AND MVT2.END_DATE='12/31/9999'
					Where 
						ACT2.END_DATE = '12/31/9999' 
						And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
						And MCE.CLM_MSTR_REF <> '-9999'
						And MCE.CLM_SECT <> '$NOOID'
						And MCE.CLAIM_SOURCE = 'OPENBOX'
						And (isNull(RDC.CLM_PD_RI_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_RI_ORIG,0) <> 0)
						And (isNull(RDC.CLM_PD_RI_USD,0) <> 0 OR isNull(RDC.CLM_RES_RI_USD,0) <> 0)
						AND ( RDC.CLM_TXN_HDR  Like 'PROCEDE%' --only Procede ceded transactions
						OR RDC.CLM_TXN_HDR  Like 'WO-PROCEDE%')  --include Procede Ceded Cash Write-Off Transactions
						And MTT.K2PERIOD_OF_TIME <= @AsOfDate
						
					group by
						MCE.CLM_MSTR_REF 
						,MCE.CLAIM_SOURCE
						,MPRI.PLCY_NAME 
						,MPRI.PLCY_NBR
						,MPRI.PLCY_CD
						,MPD.ASSRD_NAME 
						,MPD.INCEPT__1 
						,MPD.INSRD_CD 
						,MPD.PROD_CD
						,RDC.FINPRODGROUP
						,MPD.PLCY_NBR
						,MPD.RISK_LOC_ST_CD 
						,MCE.ACCIDENT_DATE 
						,MCE.EVNT_DT 
						,YEAR(MCE.ACCIDENT_DATE) 
						,CASE 
							WHEN MCE.CLM_STATUS_CD = '4' THEN 'OPEN'	  --Finalised
							WHEN MCE.CLM_STATUS_CD = 'LR2051' THEN 'OPEN' --Payment of Claims
							WHEN MCE.CLM_STATUS_CD = 'LR2049' THEN 'CLOSE'--Settlement
						END 
						,Case
							When RDC.CLM_PD_RI_ORIG <> 0 and RDC.CLM_RES_RI_ORIG  = 0  Then 'Paid'
							When RDC.CLM_RES_RI_ORIG  <> 0 and RDC.CLM_PD_RI_ORIG = 0 Then 'Reserve'
						End 
						,CASE
							When RDC.CLM_SUB_PD_ORIG != 0 Then 'SUB'
							Else ACT2.CLM_MVMT_TYP2_CD
						END 
						,ACT2.CLM_MVMT_TYP2_CD
						,ORGCUR.ORIG_CURR_CD 
						
				) CEDED
			GROUP BY 
					CEDED.CLAIMNUMBER, 
					CEDED.CLAIM_SOURCE ,
					CEDED.CEDED_MASTER_POLICY, 
					CEDED.FINTREATY , 
					CEDED.Layer_Num,
					CEDED.INSUREDNAME, 
					CEDED.Policy_EffectiveDate,
					CEDED.CARRIER,
					CEDED.PRODUCT,
					CEDED.FINPRODGROUP,
					CEDED.PLCY_NBR,
					CEDED.POLICY_SUBID, 
					CEDED.POLICY_NUMBER, 
					CEDED.State_Code,
					CEDED.DATE_REPORTED,
					CEDED.Incident_Date ,
					CEDED.ACCIDENT_YEAR,
					CEDED.CLAIM_STATUS_DESC,
					CEDED.CCY_CD

					) Claim_Ceded

					ON 
					Claim_Direct.CLAIMNUMBER =  Claim_Ceded.CLAIMNUMBER
					and Claim_Direct.CLAIM_SOURCE =  Claim_Ceded.CLAIM_SOURCE
						and Claim_Direct.Policy_EffectiveDate = Claim_Ceded.Policy_EffectiveDate
						and Claim_Direct.[PRODUCT] = Claim_Ceded.[PRODUCT]
						and Claim_Direct.PLCY_NBR = Claim_Ceded.PLCY_NBR
						and Claim_Direct.[ACCIDENT_YEAR] = Claim_Ceded.[ACCIDENT_YEAR]		
						and Claim_Direct.CCY_CD = Claim_Ceded.CCY_CD	

					)b
					left outer JOIN 
					EDW_PREPROD.[dbo].[WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY] c
					ON	b.CLAIMNUMBER =  c.CLAIMNUMBER
					and b.CLAIM_SOURCE =  c.CLAIM_SOURCE
						and b.TREATYNAME = c.TREATYNAME
						and b.POLICY_EFFECTIVE_DATE = c.[POLICY_EFFECTIVE_DATE]
						and b.[PRODUCT]  =  upper(left(replace(replace(replace(replace(c.Product,' ',''),'/',''),'-',''),'&',''),25)) 
						and b.[POLICY_SUBID] = c.[POLICY_SUBID]
						and b.[POLICY_NUMBER] =c.[POLICY_NUMBER]
						and b.[ACCIDENT_YEAR] = c.[ACCIDENTYEAR]
						and b.Layer_Num = c.Layer_Num
						and b.CCY_CD = c.CCY_CD
						and b.FINTREATY = c.FINTREATY
						and c.ASOFDATE = @DateLastMonth
					where  ( IsNull(b.ITDINCRDCEDED,0) <> 0 or IsNull(b.ITDPAIDCEDED,0) <> 0 or
								  IsNull(b.ITDPAIDCEDED,0)-IsNull(c.ITDPAIDCEDED,0) <> 0 or
								  (IsNull(b.ITDINCRDCEDED,0)-IsNull(b.ITDPAIDCEDED,0)) -(IsNull(c.ITDINCRDCEDED,0)-IsNull(c.ITDPAIDCEDED,0)) <> 0 )
								
		
		/*etl_controller:*/
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id	
						

	END TRY
BEGIN CATCH
        


        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH



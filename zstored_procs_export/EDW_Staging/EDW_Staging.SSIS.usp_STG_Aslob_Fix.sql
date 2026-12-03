-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Aslob_Fix


CREATE PROCEDURE SSIS.usp_STG_Aslob_Fix
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_STG_Aslob_Fix
	
	07/24/2009 rmotiani		Conversion SP for d:\ETL_Staging_Scripts\ASLOB_FIX.sql
	12/28/12	rmm			proc template


	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

        BEGIN TRANSACTION 
		


UPDATE 
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
SET
	TRANSACTION_ASLOB=(SELECT BE_ID FROM EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB 
				WHERE END_DATE='12/31/9999' AND TRANSACTION_ASLOB_CODE='171')
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON 
	TDS.DIRECT_MASTER_POLICY=MP.BE_ID
WHERE
	PLCY_NBR IN ('C000470/006','C000470/007','U007556549/001','U007556123/001')


-- 172 Aslob
UPDATE 
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
SET
	TRANSACTION_ASLOB=(SELECT BE_ID FROM EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB 
			WHERE END_DATE='12/31/9999' AND TRANSACTION_ASLOB_CODE='172')
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON 
	TDS.DIRECT_MASTER_POLICY=MP.BE_ID
WHERE
	PLCY_NBR IN ('C006751/001','U004130120/001')


-- 181 Aslob 
UPDATE 
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
SET
	TRANSACTION_ASLOB=(SELECT BE_ID FROM EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB 
			WHERE END_DATE='12/31/9999' AND TRANSACTION_ASLOB_CODE='181')
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON 
	TDS.DIRECT_MASTER_POLICY=MP.BE_ID
WHERE
	PLCY_NBR IN ('U000221025/001','U000506892/001')


-- 194 Aslob 
UPDATE 
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
SET
	TRANSACTION_ASLOB=(SELECT BE_ID FROM EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB 
			WHERE END_DATE='12/31/9999' AND TRANSACTION_ASLOB_CODE='194')
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON 
	TDS.DIRECT_MASTER_POLICY=MP.BE_ID
WHERE
	PLCY_NBR IN ('U003257996/001','U007183733/001')



-- BEGIN - Gray Eastaugh - June 25,2008
-- Special Case ASLOB Update as per Peter Cooper manual review, June 24, 2008.
UPDATE 
	TDS_CLAIM
SET
	CLM_TXN_ASLOB='21'
FROM
	EDW_PREPROD.dbo.TDS_CLAIM TDS_CLAIM INNER JOIN 
	(SELECT * FROM EDW_PREPROD.dbo.MAP_CLM WHERE END_DATE='12/31/9999')MC 
		ON TDS_CLAIM.CLAIM_SECTION=MC.BE_ID
WHERE
	CLM_MSTR_REF IN ('U008753067-0024','U001180511-001','U001180511/-001','U001180926/-001','U001282838-001','U007470765/-006','U007567250-0001')


UPDATE 
	TDS_CLAIM
SET
	CLM_TXN_ASLOB='10'
FROM
	EDW_PREPROD.dbo.TDS_CLAIM TDS_CLAIM INNER JOIN 
	(SELECT * FROM EDW_PREPROD.dbo.MAP_CLM WHERE END_DATE='12/31/9999')MC 
		ON TDS_CLAIM.CLAIM_SECTION=MC.BE_ID
WHERE
	CLM_MSTR_REF IN ('U001180887-001A')

-- END


-- BEGIN - Gray Eastaugh - June 25, 2008
-- Fix to 0 aslob codes on underwriting for claim transactions
UPDATE 
	TD
SET
	TRANSACTION_ASLOB=TA.TRANSACTION_ASLOB
FROM         
	EDW_PREPROD.dbo.TDS_CLAIM TC INNER JOIN
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TD ON TC.STATSHEADERSEQ = TD.STATSHEADERSEQ AND 
	     TC.STATSSECTIONSEQ = TD.StatsSecSeq INNER JOIN
        EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB TA ON TC.CLM_TXN_ASLOB = TA.TRANSACTION_ASLOB_CODE
WHERE     
(TD.TRANSACTION_BRANCH IN (28546924, 28608159, 28608163, 28902594, 28902598, 29190454, 29209786, 
                      29209790, 29209794, 29209798)) 
AND (TD.TRANSACTION_ASLOB = '42668115') 
AND (TC.CLM_TXN_ASLOB <> '0')
AND TA.END_DATE='12/31/9999'

-- END


UPDATE
	TDS
SET	
	TRANSACTION_ASLOB=
		CASE 
		WHEN TRANSACTION_ASLOB_CODE='170' AND COV_TYPE='Commercial Auto Liability' THEN '55613551'-- Commercial Auto
		WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418220' -- Other Liability Occurence
		WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD ='CM' THEN '45418230' -- Other Liability Claims Made
		WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418240' -- Products Liability Occurence
		WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD ='CM' THEN '45418250' -- Products Liability Claims Made
		ELSE 
			TDS.TRANSACTION_ASLOB
		END
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN 
	EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB ASLOB ON TDS.TRANSACTION_ASLOB=ASLOB.BE_ID AND ASLOB.[end_date] = '12/31/9999'  	INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT POLICY ON TDS.DIRECT_MASTER_POLICY=POLICY.BE_ID AND POLICY.[end_date] = '12/31/9999'   INNER JOIN
	EDW_PREPROD.dbo.ATT_COV ATT_COV ON POLICY.COV = ATT_COV.BE_ID AND ATT_COV.[end_date] = '12/31/9999'  
WHERE
	TRANSACTION_ASLOB_CODE IN ('170','180')




UPDATE
	RS
SET	
	TRANSACTION_ASLOB_OID=TDS.TRANSACTION_ASLOB
FROM
	EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN	
	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS ON RS.transaction_reference=tds.transaction_ref INNER JOIN
	EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB ASLOB ON RS.TRANSACTION_ASLOB_OID=ASLOB.BE_ID AND ASLOB.[end_date] = '12/31/9999'
WHERE
	TRANSACTION_ASLOB_CODE IN ('170','180')



-- tom quinn jan 22 2009
update edw_preprod.dbo.tds_direct_underwriting
set TRANSACTION_ASLOB = '42668139' -- 20
 from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob, EDW_PREPROD.dbo.tdS_Direct_Underwriting rs
 where aslob.START_DATE <= getdate() and aslob.END_DATE > getdate() and 
aslob.BE_ID = rs.TRANSACTION_ASLOB 
and aslob.TRANSACTION_ASLOB_NAME in ('21') 

update edw_preprod.dbo.tds_claim
set clm_txn_aslob = '20'
where clm_txn_aslob = '21'


-- tom quinn jan 26 2009


-- update tds #1
update edw_preprod.dbo.tds_direct_underwriting
set TRANSACTION_ASLOB = '45418230' --172
 from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob, EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.tdS_Direct_Underwriting rs
 where aslob.START_DATE <= getdate() and aslob.END_DATE > getdate() and 
aslob.BE_ID = rs.TRANSACTION_ASLOB and pol.BE_ID = rs.DIRECT_MaSTeR_Policy
and pol.PLCY_NBR in ('C010443/001') 
and aslob.TRANSACTION_ASLOB_NAME in ('112') 

-- update tds #2
update edw_preprod.dbo.tds_direct_underwriting
set TRANSACTION_ASLOB = '45418220' --171
 from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob, EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.tdS_Direct_Underwriting rs
 where aslob.START_DATE <= getdate() and aslob.END_DATE > getdate() and 
aslob.BE_ID = rs.TRANSACTION_ASLOB and pol.BE_ID = rs.DIRECT_MaSTeR_Policy
and pol.PLCY_NBR in ('C008636/002' , 'C009031/001', 'C009279/001' ,'C009309/001','C009796/001','C010635/001')
and aslob.TRANSACTION_ASLOB_NAME in ('194') 

-- update tds #3
update edw_preprod.dbo.tds_direct_underwriting
set TRANSACTION_ASLOB = '45418220' --171
 from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob, EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.tdS_Direct_Underwriting rs
 where aslob.START_DATE <= getdate() and aslob.END_DATE > getdate() and 
aslob.BE_ID = rs.TRANSACTION_ASLOB and pol.BE_ID = rs.DIRECT_MaSTeR_Policy
and pol.PLCY_NBR in ('P009169/001N' , 'P010839/001N')
and aslob.TRANSACTION_ASLOB_NAME in ('10') 

-- update tds #4
update edw_preprod.dbo.tds_direct_underwriting
set TRANSACTION_ASLOB = '45418220' --171
 from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob, EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.tdS_Direct_Underwriting rs
 where aslob.START_DATE <= getdate() and aslob.END_DATE > getdate() and 
aslob.BE_ID = rs.TRANSACTION_ASLOB and pol.BE_ID = rs.DIRECT_MaSTeR_Policy
and pol.PLCY_NBR in ('P009169/001N' , 'P010839/001N')
and aslob.TRANSACTION_ASLOB_NAME in ('20') 



						
		/*Gather info for etl_controller*/
			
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
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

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


-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_PostETLInsertUncoded_Amount



CREATE PROCEDURE [dbo].[usp_PostETLInsertUncoded_Amount]


AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_PostETLInsertUncoded_Amount]
            **   Desc:     updates table
            **   Tables:   Edw_Staging-Multi table update
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                
/*
Account Staging Tables Insert Uncoded List

1.STG_ACCT_CBE_AccountMaster
2.STG_ACCT_CBE_Minor_AC_TYPE
3.STG_ACCT_CBE_Major_AC_TYPE
4.STG_ACCT_CBE_Branch
5. STG_ACCT_CBE_AllocationSource
6. STG_ACCT_CBE_EntryUser
7. STG_ACCT_CBE_AllocationMethod
8.STG_ACCT_CBE_AllocationSessionStatus
9.STG_ACCT_CBE_PaidAmount  
10.STG_ACCT_CBE_AllocBalLevel
*/

-----------------------------------------------------------------------------------------------------------------------------

--1.AccountMaster

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_AccountMaster
                      (ACCT_MST_CD, ACCT_MST_NAME, ACCT_CD, SUB_ACCT_CD, MJR_AC_TYPE_CD, MNR_AC_TYPE_CD,ACCT_BRANCH_CD)
VALUES     ('-9999', 'Uncoded', '-9999', '-9999', '-9999', '-9999','-9999')

-----------------------------------------------------------------------------------------------------------------------------
--2.Minor_AC_TYPE

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_Minor_AC_TYPE
                      (MNR_AC_TYPE_CD, MNR_AC_TYPE_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--3.Major_AC_TYPE

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_Major_AC_TYPE
                      (MJR_AC_TYPE_CD, MJR_AC_TYPE_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------

--4.ACCT_Branch

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_Branch
                      (ACCT_BRANCH_CD, ACCT_BRANCH_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------

---5. STG_ACCT_CBE_AllocationSource

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_AllocationSource
                      (ALLOC_SRC_CD, ALLOC_SRC_NAME)
VALUES     ('-9999', 'Uncoded')


-----------------------------------------------------------------------------------------------------------------------------
---6. STG_ACCT_CBE_EntryUser

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_EntryUser
                      (ENT_USR_CD, ENT_USR_NAME)
VALUES     ('-9999', 'Uncoded');

-----------------------------------------------------------------------------------------------------------------------------
----7. STG_ACCT_CBE_AllocationMethod

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_AllocationMethod
                      (ALLOC_MTHD_CD, ALLOC_MTHD_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
----8.STG_ACCT_CBE_AllocationSessionStatus

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_AllocationSessionStatus
                      (ALLOC_SESS_STS_CD, ALLOC_SESS_STS_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
-- RMM 12/21/11 added IF NOT EXISTS to prevent PK violation error
----9.STG_ACCT_CBE_PaidAmount
IF NOT EXISTS (select * from edw_staging.dbo.STG_ACCT_CBE_PaidAmount where PAID_AMT_CD = '-9999')
BEGIN 
	INSERT INTO edw_staging.dbo.STG_ACCT_CBE_PaidAmount	(PAID_AMT_CD, PAID_AMT_NAME) VALUES     ('-9999', 'Not Entered');
END

IF NOT EXISTS (select * from edw_staging.dbo.STG_ACCT_CBE_PaidAmount where PAID_AMT_CD = '2')
BEGIN 
	INSERT INTO edw_staging.dbo.STG_ACCT_CBE_PaidAmount (PAID_AMT_CD, PAID_AMT_NAME)VALUES     ('2', 'Paid Amount Entered');
END

-----------------------------------------------------------------------------------------------------------------------------

---10.STG_ACCT_CBE_AllocBalLevel

INSERT INTO edw_staging.dbo.STG_ACCT_CBE_AllocBalLevel
                      (AllocBalLevel_CD, AllocBalLevel_NAME)
VALUES     ('-9999', 'Uncoded')

INSERT INTO edw_staging.dbo.STG_CBE_PreAllocationGroup
                      (PREALLOC_GRP_CD, PREALLOC_GRP_NAME)
VALUES     ('-9999', 'Uncoded')




                                                                                                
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

END





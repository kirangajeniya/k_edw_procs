-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_PostETLInsertUncoded_Claim



CREATE PROCEDURE [dbo].[usp_PostETLInsertUncoded_Claim]


AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_PostETLInsertUncoded_Claim]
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
Claim Staging Table Uncoded Insert List

1.STG_CLM_CBE_ClaimType
2.STG_CLM_CBE_ClaimStatus
3.STG_CLM_CBE_LossArea
4.STG_CLM_CBE_DateOfLossQual
5.STG_CLM_CBE_LossCause
6.STG_CLM_CBE_OriginatingBranch
7.STG_CLM_CBE_Subrogation
8.STG_CLM_CBE_DenialReason
9.STG_CLM_CBE_NarrativeGroup
10.STG_CLM_CBE_Action
11.STG_CLM_CBE_IntegratedOccurrence
12.STG_CLM_CBE_LossAnalysis2
13.STG_CLM_CBE_LossAnalysis3
14.STG_CLM_CBE_LossAnalysis4
15.STG_CLM_CBE_Level1Catastrophe
16.STG_CLM_CBE_Level2Catastrophe
17.STG_CLM_CBE_Level3Catastrophe
18.STG_CLM_CBE_ThirdMovementType
19.STG_CLM_CBE_SecondMovementType
20.STG_CLM_CBE_FirstMovementType
21.STG_CLM_CBE_ClaimHandler
22.STG_CLM_TDS_CBE_ClaimMvmtType2
23.STG_CLM_TDS_CBE_FGUAmount
24.STG_CLM_TDS_CBE_OutstandingPayment
25.STG_CLM_TDS_CBE_GGNOutstandingType
26.STG_CLM_CBE_Claim
27.STG_CLM_CBE_ClaimsSection
28.STG_CLM_CBE_UserLastUpdated
29.STG_CLM_CBE_AuthorizedBy
30.STG_CLM_TDS_CBE_AuthorisationStatus
31.STG_CLM_TDS_CBE_OS_Status
32.STG_CLM_TDS_CBE_ClaimUser

*/
IF NOT EXISTS (SELECT * FROM edw_staging.dbo.STG_CLM_CBE_ClaimType WHERE CLM_TYPE_CD = '-9999')
BEGIN
-----------------------------------------------------------------------------------------------------------------------------
--1.ClaimType

INSERT INTO edw_staging.dbo.STG_CLM_CBE_ClaimType
                      (CLM_TYPE_CD, CLM_TYPE_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--2.ClaimStatus

INSERT INTO edw_staging.dbo.STG_CLM_CBE_ClaimStatus
                      (CLM_STAT_CD, CLM_STAT_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--3.LossArea

--INSERT INTO edw_staging.dbo.STG_CLM_CBE_LossArea
--                      (LOSS_AREA_CD, LOSS_AREA_NAME)
--VALUES     ('-9999', 'Uncoded')
INSERT INTO edw_staging.dbo.STG_CLM_CBE_LossArea
                      (LOSS_AREA_CD, LOSS_AREA_NAME)
SELECT  '-9999', 'Uncoded'
WHERE NOT EXISTS(SELECT *
FROM  edw_staging.dbo.STG_CLM_CBE_LossArea
WHERE LOSS_AREA_CD = '-9999')
-----------------------------------------------------------------------------------------------------------------------------
--4.DateOfLossQual

INSERT INTO edw_staging.dbo.STG_CLM_CBE_DateOfLossQual
                      (DT_LOSS_QUAL_CD, DT_LOSS_QUAL_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--5.LossCause

INSERT INTO edw_staging.dbo.STG_CLM_CBE_LossCause
                      (LOSS_ANLYS_CD, LOSS_ANLYS_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--6.OriginatingBranch

INSERT INTO edw_staging.dbo.STG_CLM_CBE_OriginatingBranch
                      (ORGN_BRANCH_CD, ORGN_BRANCH_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--7.Subrogation

INSERT INTO edw_staging.dbo.STG_CLM_CBE_Subrogation
                      (SBRGTN_CD, SBRGTN_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--8.DenialReason

INSERT INTO edw_staging.dbo.STG_CLM_CBE_DenialReason
                      (DNL_REASON_CD, DNL_REASON_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--9.NarrativeGroup

INSERT INTO edw_staging.dbo.STG_CLM_CBE_NarrativeGroup
                      (NRTV_GRP_CD, NRTV_GRP_NAME, DOC_PATH)
VALUES     ('-9999', 'Uncoded', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--10.Action

INSERT INTO edw_staging.dbo.STG_CLM_CBE_Action
                      (ACTN_CD, ACTN_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--11.IntegratedOccurrence

INSERT INTO edw_staging.dbo.STG_CLM_CBE_IntegratedOccurrence
                      (INTGRTD_OCC_CD, INTGRTD_OCC_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--12.LossAnalysis2

INSERT INTO edw_staging.dbo.STG_CLM_CBE_LossAnalysis2
                      (LOSS_ANLYS2_CD, LOSS_ANLYS2_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--13.LossAnalysis3

insert into edw_staging.dbo.STG_CLM_CBE_LossAnalysis3
                      (LOSS_ANLYS3_CD, LOSS_ANLYS3_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--14.LossAnalysis4

insert into edw_staging.dbo.STG_CLM_CBE_LossAnalysis4
                      (LOSS_ANLYS4_CD, LOSS_ANLYS4_NAME)
VALUES     ('-9999', 'Uncoded')


-----------------------------------------------------------------------------------------------------------------------------
--15.Level1Catastrophe

insert into edw_staging.dbo.STG_CLM_CBE_Level1Catastrophe
                      (LVL1_CAT_CD, LVL1_CAT_NAME, LVL1_CAT_QUAL)
VALUES     ('-9999', 'Uncoded', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--16.Level2Catastrophe

insert into edw_staging.dbo.STG_CLM_CBE_Level2Catastrophe
                      (LVL2_CAT_CD, LVL2_CAT_NAME, LVL2_CAT_QUAL)
VALUES     ('-9999', 'Uncoded', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--17.Level3Catastrophe

insert into edw_staging.dbo.STG_CLM_CBE_Level3Catastrophe
                      (LVL3_CAT_CD, LVL3_CAT_NAME, LVL3_CAT_QUAL)
VALUES     ('-9999', 'Uncoded', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--18.ThirdMovementType

insert into edw_staging.dbo.STG_CLM_CBE_ThirdMovementType
                      (MVMT3_TYP1_LST_MVD_CD, MVMT3_TYP1_LST_MVD_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--19.SecondMovementType

insert into edw_staging.dbo.STG_CLM_CBE_SecondMovementType
                      (MVMT2_TYP1_LST_MVD_CD, MVMT2_TYP1_LST_MVD_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--20.FirstMovementType

insert into edw_staging.dbo.STG_CLM_CBE_FirstMovementType
                      (MVMT1_TYP1_LST_MVD_CD, MVMT1_TYP1_LST_MVD_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--21.ClaimHandler

insert into edw_staging.dbo.STG_CLM_CBE_ClaimHandler
                      (CLM_HNDLR_CD, CLM_HNDLR_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--22.ClaimMvmtType2

insert into edw_staging.dbo.STG_CLM_TDS_CBE_ClaimMvmtType2
                      (CLM_MVMT_TYP2_CD, CLM_MVMT_TYP2_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--23.FGUAmount

insert into edw_staging.dbo.STG_CLM_TDS_CBE_FGUAmount
                      (FGU_AMT_CD, FGU_AMT_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--24.OutstandingPayment

insert into edw_staging.dbo.STG_CLM_TDS_CBE_OutstandingPayment
                      (OUTSNG_PAYMT_CD, OUTSNG_PAYMT_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--25.GGNOutstandingType

insert into edw_staging.dbo.STG_CLM_TDS_CBE_GGNOutstandingType
                      (GGN_OUTSNG_TYP_CD, GGN_OUTSNG_TYP_NAME)
VALUES     ('-9999', 'Uncoded')
-----------------------------------------------------------------------------------------------------------------------------
--26.Claim



insert into edw_staging.dbo.STG_CLM_CBE_Claim
                      (CLM_CD, CLM_NAME, CLM_MST_REF,MSTR_PLCY_CD, CLM_TYPE_CD, CLM_STAT_CD, LOSS_BRKR_REF1, LOSS_BRKR_REF2, DT_LOSS_FROM, DT_LOSS_TO, 
                      EVNT_DT, ADVSD_DT, ATTACH_DT, DT_LAST_MVMT,DT_LAST_SEEN, NEXT_REV_DT,CLM_CLSD_DT, DT_LAST_UPDT, DT_LOSS_QUAL_CD, LVL1_CAT_CD, LVL2_CAT_CD, 
                      LVL3_CAT_CD, HNDL_BRANCH_CD, ORGN_BRANCH_CD, SBRGTN_CD, DNL_REASON_CD, ACTN_CD, CLM_HNDLR_CD, EMP_CLM_HNDLR_CD, 
                      INTGRTD_OCC_CD, NRTV_GRP_CD, CLMT_CD, LOSS_BRKR_CD, ASSRD_CD, USR_LAST_UPDT_CD, LOSS_AREA_CD, LOSS_CAUSE_CD, 
                      LOSS_ANLYS2_CD, LOSS_ANLYS3_CD, LOSS_ANLYS4_CD)
VALUES     ('-9999', 'Uncoded', '-9999','-9999', '-9999', '-9999', '-9999', '-9999', '01/01/1900', '01/01/1900','01/01/1900','01/01/1900', '01/01/2001', '01/01/1900', '01/01/1900', '01/01/1900', 
                      '01/01/1900', '01/01/1900', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', 
                      '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999')

-----------------------------------------------------------------------------------------------------------------------------
--27.ClaimsSection

insert into edw_staging.dbo.STG_CLM_CBE_ClaimsSection
                      (CLM_CD, SECT_CD, SECT_NAME, UALN_TYP, PART_GRP_NUM, MJR_PART_TYP_CD, MJR_PART_TYP, MVMT1_TYP1_LST_MVD_CD,MVMT2_TYP1_LST_MVD_CD, MVMT3_TYP1_LST_MVD_CD,AUTH_BY_CD)
VALUES     ('-9999','-9999', 'Uncoded', 'Uncoded', '-9999', '-9999', 'Uncoded', '-9999', '-9999', '-9999','-9999')


-----------------------------------------------------------------------------------------------------------------------------
--28.UserLastUpdated

insert into edw_staging.dbo.STG_CLM_CBE_UserLastUpdated
                      (USER_LAST_UPDT_CD, USR_LAST_UPDT_NAME, FirstName, LastName)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------
--29.AuthorizedBy

insert into edw_staging.dbo.STG_CLM_CBE_AuthorizedBy
                      (AUTH_BY_CD, AUTH_BY_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------

--30.AuthorisationStatus

insert into edw_staging.dbo.STG_CLM_TDS_CBE_AuthorisationStatus
                      (AUTH_STATUS_CD, AUTH_STATUS_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------

--31. OS_Status

insert into edw_staging.dbo.STG_CLM_TDS_CBE_OS_Status
                      (OS_STATUS_CD, OS_STATUS_NAME)
VALUES     ('-9999', 'Uncoded')

-----------------------------------------------------------------------------------------------------------------------------

--32. ClaimUser

insert into edw_staging.dbo.STG_CLM_TDS_CBE_ClaimUser
                      (CLM_USER_CD, CLM_USER_NAME, FirstName, LastName)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')


                                                                                                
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
END 
                                                                                                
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






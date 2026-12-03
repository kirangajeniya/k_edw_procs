-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_AWW_03_Update_Affiliate_Table


CREATE PROCEDURE [dbo].[usp_AWW_03_Update_Affiliate_Table]
AS /*****************************************************************************
	**		Name:	[dbo].[usp_AWW_03_Update_Affiliate_Table]
	**		Desc:	Populating Affiliate Table
	**		Tables:  EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
	**	 			
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		06/14/2013	Dipen Shah			EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW is a Affiliate table for AWW
											Project.
	**		12/01/2014	Gray Eastagh		Change to undo Brokerage/Specialty mappings for Bermuda/BDA where products are one of these('C9','AVAL','AVGA','AVAS'
	**		12/23/2014	Tom Quinn			Added Standalone logic
	**		10/12/2021	Tom Pickrell		Add logic to delete duplicate row for policies 'P051387/001' & 'TC43185/001'
	**		2025-03-28	Seva Posviatenko	RPT-39 Adding population for two new columns [PremiumCollection], [PlacementType]
	**		2025-04-25	Seva Posviatenko	Delete duplicate rows for policies 'P097948/001','P098025/001' by Tom P. request
	**		10/13/2025	Tom Pickrell		Update logic to delete duplicate rows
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  1
                    FROM    dbo.sysobjects
                    WHERE   id = OBJECT_ID(N'[dbo].[usp_AWW_03_Update_Affiliate_Table]')
                            AND OBJECTPROPERTY(id, N'IsProcedure') = 1 )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN

            BEGIN TRY 

                BEGIN TRANSACTION 

                TRUNCATE TABLE EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW

                INSERT  INTO [EDW_PREPROD].[dbo].[ATT_PLCY_AFFILIATE_EDW]
                        ( [PLCY_NBR] ,
                          [AFFILIATE_BUSINESSTYPE] ,
                          [AFFILIATE_BUSINESSTYPE_NAME] ,
                          [AFFILIATE_BRANCH] ,
                          [AFFILIATE_BRANCH_CD] ,
                          [AFFILIATE_BRANCH_NAME] ,
                          [AFFILIATE_DEPT] ,
                          [AFFILIATE_DEPT_CD] ,
                          [AFFILIATE_DEPT_NAME] ,
                          [AFFILIATE_BRCH_GROUP] ,
                          [Affiliate_Branch_Group_CD] ,
                          [AFFILIATE_BRANCH_GROUP_NAME] ,
                          [AFFILIATE_PLCY_LOB] ,
                          [AFFILIATE_PLCY_LOB_CD] ,
                          [AFFILIATE_PLCY_LOB_NAME] ,
                          [MSTR_PLCY_NBR] ,
                          [AFFILIATE_GL_T1CODE]
                        )
--- Affiliate policies
                        SELECT DISTINCT
                                attp.PLCY_NBR ,
                                attp.US_BUSINESS_TYPE_FLAG AS AFFILIATE_BUSINESSTYPE ,
                                attp.US_BUSINESS_TYPE AS AFFILIATE_BUSINESSTYPE_NAME ,
                                mpd.BRANCH AS AFFILIATE_BRANCH ,
                                mpd.BRANCH_CD AS AFFILIATE_BRANCH_CD ,
                                mpd.BRANCH_NAME AS AFFILIATE_BRANCH_NAME ,
                                mpd.PLCY_PROD_DEPT AS AFFILIATE_DEPT ,
                                mpd.PLCY_PROD_DEPT_CD AS AFFILIATE_DEPT_CD ,
                                mpd.PLCY_PROD_DEPT_NAME AS AFFILIATE_DEPT_NAME ,
                                mpd.BRCH_GRP AS AFFILIATE_BRCH_GROUP ,
                                mpd.BRCHGRP_CD AS Affiliate_Branch_Group_CD ,
                                mpd.BRCH_GRP_NAME AS AFFILIATE_BRANCH_GROUP_NAME ,
                                mpd.PLCY_LOB AS AFFILIATE_PLCY_LOB ,
                                mpd.PLCY_LOB_CD AS AFFILIATE_PLCY_LOB_CD ,
                                mpd.PLCY_LOB_NAME AS AFFILIATE_PLCY_LOB_NAME ,
                                bb.MSTR_PLCY_NBR ,
                                ISNULL(AMACG.Affiliate_T1, 'ZZZ') AS AFFILIATE_GL_T1CODE
                        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                                INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                                INNER JOIN ( SELECT DISTINCT
                                                    ATTP.PLCY_NBR AS MSTR_PLCY_NBR ,
                                                    MPD.BRANCH_CD AS MASTER_BRANCH_CD ,
                                                    attp.US_BUSINESS_TYPE_FLAG AS MASTER_US_BUSINESS_TYPE_FLAG
                                             FROM   EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                                                    INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                                             WHERE  MasterAffiliateFlag IN (
                                                    'M' )
                                           ) bb ON bb.MSTR_PLCY_NBR = attp.MasterPolicyNumber
                                LEFT JOIN DM_Datastandard.dbo.AWW_Master_Affiliate_Coding_Grid Amacg ON mpd.BRANCH_CD = Amacg.Affiliate_Code_In_EDW COLLATE database_default
                                                              AND Amacg.Affiliate_Business_Type = attp.US_BUSINESS_TYPE_FLAG COLLATE database_default
                                                              AND bb.MASTER_US_BUSINESS_TYPE_FLAG = Amacg.Master_Business_Type  COLLATE database_default
                                                              AND bb.MASTER_BRANCH_CD = Amacg.Master_Code_In_EDW  COLLATE database_default
                        WHERE   attp.MasterAffiliateFlag IN ( 'A' )


--- Standalone policies
                INSERT  INTO [EDW_PREPROD].[dbo].[ATT_PLCY_AFFILIATE_EDW]
                        ( [PLCY_NBR] ,
                          [AFFILIATE_BUSINESSTYPE] ,
                          [AFFILIATE_BUSINESSTYPE_NAME] ,
                          [AFFILIATE_BRANCH] ,
                          [AFFILIATE_BRANCH_CD] ,
                          [AFFILIATE_BRANCH_NAME] ,
                          [AFFILIATE_DEPT] ,
                          [AFFILIATE_DEPT_CD] ,
                          [AFFILIATE_DEPT_NAME] ,
                          [AFFILIATE_BRCH_GROUP] ,
                          [Affiliate_Branch_Group_CD] ,
                          [AFFILIATE_BRANCH_GROUP_NAME] ,
                          [AFFILIATE_PLCY_LOB] ,
                          [AFFILIATE_PLCY_LOB_CD] ,
                          [AFFILIATE_PLCY_LOB_NAME] ,
                          [MSTR_PLCY_NBR] ,
                          [AFFILIATE_GL_T1CODE]
                        )
                        SELECT DISTINCT
                                attp.PLCY_NBR ,
                                attp.US_BUSINESS_TYPE_FLAG AS AFFILIATE_BUSINESSTYPE ,
                                attp.US_BUSINESS_TYPE AS AFFILIATE_BUSINESSTYPE_NAME ,
                                mpd.BRANCH AS AFFILIATE_BRANCH ,
                                mpd.BRANCH_CD AS AFFILIATE_BRANCH_CD ,
                                mpd.BRANCH_NAME AS AFFILIATE_BRANCH_NAME ,
                                mpd.PLCY_PROD_DEPT AS AFFILIATE_DEPT ,
                                mpd.PLCY_PROD_DEPT_CD AS AFFILIATE_DEPT_CD ,
                                mpd.PLCY_PROD_DEPT_NAME AS AFFILIATE_DEPT_NAME ,
                                mpd.BRCH_GRP AS AFFILIATE_BRCH_GROUP ,
                                mpd.BRCHGRP_CD AS Affiliate_Branch_Group_CD ,
                                mpd.BRCH_GRP_NAME AS AFFILIATE_BRANCH_GROUP_NAME ,
                                mpd.PLCY_LOB AS AFFILIATE_PLCY_LOB ,
                                mpd.PLCY_LOB_CD AS AFFILIATE_PLCY_LOB_CD ,
                                mpd.PLCY_LOB_NAME AS AFFILIATE_PLCY_LOB_NAME ,
                                bb.MSTR_PLCY_NBR ,
                                ISNULL(AMACG.Affiliate_T1, 'ZZZ') AS AFFILIATE_GL_T1CODE
                        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                                INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                                INNER JOIN ( SELECT DISTINCT
                                                    PolicyNumber COLLATE Latin1_General_CI_AI AS MSTR_PLCY_NBR ,
                                                    MasterBranchCode AS MASTER_BRANCH_CD ,
                                                    MasterBusinessTypeCode AS MASTER_US_BUSINESS_TYPE_FLAG
                                             FROM   EDW_Staging.dbo.STG_CBE_AWW
                                             WHERE  TypeAWW = 'S'
                                           ) bb ON bb.MSTR_PLCY_NBR = attp.MasterPolicyNumber
                                LEFT JOIN DM_Datastandard.dbo.AWW_Master_Affiliate_Coding_Grid Amacg ON mpd.BRANCH_CD = Amacg.Affiliate_Code_In_EDW COLLATE database_default
                                                              AND Amacg.Affiliate_Business_Type = attp.US_BUSINESS_TYPE_FLAG COLLATE database_default
                                                              AND bb.MASTER_US_BUSINESS_TYPE_FLAG = Amacg.Master_Business_Type  COLLATE database_default
                                                              AND bb.MASTER_BRANCH_CD = Amacg.Master_Code_In_EDW  COLLATE database_default
                        WHERE   attp.MasterAffiliateFlag IN ( 'S' )


-- Change any Bermuda C9,AVAL,AVGA,AVAS back to International flags
                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
                SET     AFFILIATE_BUSINESSTYPE_NAME = 'International' ,
                        AFFILIATE_BUSINESSTYPE = 'I' ,
                        AFFILIATE_GL_T1CODE = 'I' + RIGHT(AFFILIATE_GL_T1CODE,
                                                          LEN(AFFILIATE_GL_T1CODE)
                                                          - 1)
                FROM    EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON Aff.PLCY_NBR = ATT_POL.PLCY_NBR
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON ATT_POL.MSTR_PLCY_CD = POL.MSTR_PLCY_CD
                WHERE   POL.BRANCH_CD IN ( 'BERMUDA', 'BDA' )
                        AND POL.PLCY_PROD_DEPT_CD IN ( 'C9', 'AVAL', 'AVGA',
                                                       'AVAS' )

                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
				SET     [AFFILIATE_PremiumCollection] = ISNULL(CBE.[PremiumCollection], ''),
				        [AFFILIATE_PlacementType] = ISNULL(CBE.[PlacementType], '')
				FROM    EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF
				        LEFT JOIN EDW_Staging.dbo.STG_CBE_AWW CBE on CBE.PolicyNumber COLLATE Database_default = aff.PLCY_NBR

-- delete duplicate row for policies 'P051387/001' & 'TC43185/001'
		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where PLCY_NBR = 'P051387/001'  and AFFILIATE_PLCY_LOB_CD <> 'GEN'

		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where PLCY_NBR = 'TC43185/001'  and AFFILIATE_PLCY_LOB_CD <> 'TC95'

		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where plcy_nbr IN ('P097948/001','P098025/001') and AFFILIATE_PLCY_LOB_CD <> 'E100'

		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where PLCY_NBR = 'C090988/001' and AFFILIATE_PLCY_LOB_CD <> 'C1T'

		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where PLCY_NBR in ('C090988/002','C090988/003')  and AFFILIATE_PLCY_LOB_CD <> 'C1K'

		delete from EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
		where PLCY_NBR = 'TC30268/001'  and AFFILIATE_PLCY_LOB_CD <> 'NPAY'

		delete from [EDW_PREPROD].[dbo].[ATT_PLCY_AFFILIATE_EDW]
		where AFFILIATE_PLCY_LOB_CD = '-9999' and plcy_nbr not in ('C063346/001','P15098V16A','C102391/001')

/*Gather info for etl_controller*/
			
                SET @vn_rows_processed = ROWCOUNT_BIG()
                SET @vn_last_processed_event_id = SCOPE_IDENTITY()
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id)
                                         
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     etl.dbo.DAY
                                               WHERE    today = 1
                                             )    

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
                        ROLLBACK TRANSACTION;
                    END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH	

        END


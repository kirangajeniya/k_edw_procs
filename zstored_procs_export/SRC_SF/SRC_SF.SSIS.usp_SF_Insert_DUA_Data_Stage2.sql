-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_DUA_Data_Stage2


CREATE PROCEDURE [SSIS].[usp_SF_Insert_DUA_Data_Stage2]
AS
    BEGIN
/**********************************************************************************************************
* SP Name:usp_SF_Insert_DUA_Data_Stage2
* Parameters: None
*           
*  
* Purpose:  Populate Master Policy _Load tables from DUA staging tables for population into Salesforce
            * Created By: tmquinn
* Created On: 08/20/2018
* Modified by:
* 08/20/2018    TQ      Initial version
* 08/24/2018    Tq      Added contract link to avoid overwrites
* 09/07/2018    Tq      Added Replicate step for Master Policies to get latest contract iNfo from Salesforce
*********************************************************************************************************/
        SET NOCOUNT ON
        DECLARE @vsPrintMessage NVARCHAR(2000)= ''
        BEGIN TRY
            EXEC ETL.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage2'
            -- refresh EDW_Master__c info to get any updated contracts
            EXEC SRC_SF.dbo.SF_Replicate 'SALESFORCE', 'EDW_Master__c';
----------------- Code begins Here
            TRUNCATE TABLE SRC_SF.dbo.EDW_Master__c_Load;
            INSERT  INTO [dbo].[EDW_Master__c_Load]
                    ( [Id] ,
                      [Error] ,
                      [Contract__c] ,
                      [Gross_Loss_ALAE_Incurred_USD__c] ,
                      [Gross_Loss_ALAE_Paid_USD__c] ,
                      [Gross_Loss_ALAE_Reserve_USD__c] ,
                      [Master_EPI_AW_Share_USD__c] ,
                      [Master_EPI_USD__c] ,
                      [Master_Policy_Agreement_Type__c] ,
                      [Master_Policy_Assured_Legal_Name__c] ,
                      [Master_Policy_Branch__c] ,
                      [Master_Policy_Expiry_Date__c] ,
                      [Master_Policy_Inception_Date__c] ,
                      [Master_Policy_Name__c] ,
                      [Master_Policy_Number__c] ,
                      [Master_Policy_Product_Department_Name__c] ,
                      [Master_Policy_Source__c] ,
                      [Master_Policy_Status__c] ,
                      [Master_UMR_Broker_Ref__c] ,
                      [Master_Underwriting_Year__c] ,
                      [Net_Premium_USD__c] ,
                      [Original_Currency_Code__c] ,
                      [OwnerId] ,
                      [Premium_USD__c] ,
                      [Reporting_Line__c] ,
                      [EDW_Id__c]
                    )
                    SELECT  [Id] = NULL ,
                            [Error] = NULL ,
                            [Contract__c] = CASE WHEN sfdc.Contract__c IS NULL THEN NULL ELSE sfdc.Contract__c END,
                            [Gross_Loss_ALAE_Incurred_USD__c] = Gross_Loss___ALAE_Incurred__USD_ ,
                            [Gross_Loss_ALAE_Paid_USD__c] = Gross_Loss___ALAE_Paid__USD_ ,
                            [Gross_Loss_ALAE_Reserve_USD__c] = Gross_Loss___ALAE_Reserve__USD_ ,
                            [Master_EPI_AW_Share_USD__c] = MasterEPIAWShareUSD_calc ,
                            [Master_EPI_USD__c] = Master_EPI__USD_calc ,
                            [Master_Policy_Agreement_Type__c] = Master_Agreement_Type ,
                            [Master_Policy_Assured_Legal_Name__c] = Master_Assured_Legal_Name ,
                            [Master_Policy_Branch__c] = Master_Branch ,
                            [Master_Policy_Expiry_Date__c] = Master_Policy_Expiry_Date ,
                            [Master_Policy_Inception_Date__c] = Master_Policy_Inception_Date ,
                            [Master_Policy_Name__c] = Master_Policy_Name ,
                            [Master_Policy_Number__c] = Master_Policy_Number ,
                            [Master_Policy_Product_Department_Name__c] = Master_Product_Department_Name ,
                            [Master_Policy_Source__c] = Master_Policy_Source ,
                            [Master_Policy_Status__c] = Master_Policy_Status ,
                            [Master_UMR_Broker_Ref__c] = Master_UMR ,
                            [Master_Underwriting_Year__c] = Master_Underwriting_Year ,
                            [Net_Premium_USD__c] = Net_Premium__USD_ ,
                            [Original_Currency_Code__c] = Master_Policy_Currency_Code ,
                            [OwnerId] = '00570000005DmnqAAC' ,
                            [Premium_USD__c] = Premium__USD_ ,
                            [Reporting_Line__c] = Reporting_Line__ ,
                            [EDW_Id__c] = Master_Policy_Number
                    FROM    SRC_SF.dbo.tmp_Rep01_Final_NoOriginal rep01
                    LEFT OUTER JOIN src_sf.dbo.EDW_Master__c sfdc ON sfdc.EDW_Id__c = rep01.Master_Policy_Number COLLATE DATABASE_DEFAULT
                    ORDER BY 3;
-- SELECT * FROM src_sf.dbo.EDW_Master__c_Load;
----------------- Code ends Here
            EXEC ETL.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage2' 
        END TRY
        BEGIN CATCH
            EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH
        SET NOCOUNT OFF
    END

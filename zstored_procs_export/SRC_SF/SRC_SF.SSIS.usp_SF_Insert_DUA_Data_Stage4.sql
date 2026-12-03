-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_DUA_Data_Stage4


CREATE PROCEDURE [SSIS].[usp_SF_Insert_DUA_Data_Stage4]
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_Insert_DUA_Data_Stage4
* Parameters: None
*			
*  
* Purpose:	Replicate Matser policies from salesforce, then insert data into Decs Load table
			* Created By: tmquinn
* Created On: 08/20/2018
* Modified by:
* 08/20/2018	TQ		Initial version
* 

*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            EXEC ETL.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage4'

----------------- Code begins Here

-- Replicate Master data from SFDC
            EXEC SRC_SF.dbo.SF_Replicate 'SALESFORCE', 'EDW_Master__c';

-- Load data into Decs table

            TRUNCATE TABLE SRC_SF.dbo.EDW_Decs__c_Load;

            INSERT  INTO [dbo].[EDW_Decs__c_Load]
                    ( [Id] ,
                      [Error] ,
                      [Acquisition_Cost_Original__c] ,
                      [Acquisition_Cost_USD__c] ,
                      [Aorta_Premium_USD__c] ,
                      [AP_Range__c] ,
                      [Assured_Legal_Name__c] ,
                      [Brokerage_Original__c] ,
                      [Brokerage_USD__c] ,
                      [Commission_Original__c] ,
                      [Commission_USD__c] ,
                      [Contract__c] ,
                      [Dec_Policy_Name__c] ,
                      [Detailed_Declaration_Currency_Code__c] ,
                      [DUA_Master_Policy__c] ,
                      [EDW_Dec_Id__c] ,
                      [EDW_Id__c] ,
                      [Expiry_Date__c] ,
                      [Inception_Date__c] ,
                      [Limit_Original__c] ,
                      [Limit_USD__c] ,
                      [Miscellaneous_Expense_Original__c] ,
                      [Miscellaneous_Expense_USD__c] ,
                      [Part_Of_Original__c] ,
                      [Part_Of_USD__c] ,
                      [Policy_Number_Dec_ref__c] ,
                      [Policy_Source__c] ,
                      [Policy_Status__c] ,
                      [Premium_Original__c] ,
                      [Premium_USD__c] ,
                      [Product_Department_Name__c] ,
                      [Section_Detail_Name__c] ,
                      [Underwriter_Name__c] ,
                      [Underwriting_Year__c] ,
                      [Decs_Policy_Branch__c]
                    )
                    SELECT  [Id] = NULL ,
                            [Error] = NULL ,
                            [Acquisition_Cost_Original__c] = Acquisition_Cost__Original_ ,
                            [Acquisition_Cost_USD__c] = Acquisition_Cost__USD_ ,
                            [Aorta_Premium_USD__c] = NULL ,
                            [AP_Range__c] = NULL ,
                            [Assured_Legal_Name__c] = CONVERT(VARCHAR(100), Assured_Legal_Name) ,
                            [Brokerage_Original__c] = Brokerage__Original_ ,
                            [Brokerage_USD__c] = Brokerage__USD_ ,
                            [Commission_Original__c] = Commission__Original_ ,
                            [Commission_USD__c] = Commission__USD_ ,
                            [Contract__c] = NULL ,
                            [Dec_Policy_Name__c] = Policy_Name ,
                            [Detailed_Declaration_Currency_Code__c] = CONVERT(VARCHAR(25), Detailed_Declaration_Currency_Code) ,
                            [DUA_Master_Policy__c] = masters.Id , --- lookup
                            [EDW_Dec_Id__c] = EDW_Dec_Id ,
                            [EDW_Id__c] = Master_Policy_Number ,
                            [Expiry_Date__c] = Expiry_Date ,
                            [Inception_Date__c] = Inception_Date ,
                            [Limit_Original__c] = NULL ,
                            [Limit_USD__c] = NULL ,
                            [Miscellaneous_Expense_Original__c] = Miscellaneous_Expense__Original_ ,
                            [Miscellaneous_Expense_USD__c] = Miscellaneous_Expense__USD_ ,
                            [Part_Of_Original__c] = NULL ,
                            [Part_Of_USD__c] = NULL ,
                            [Policy_Number_Dec_ref__c] = Policy_Number ,
                            [Policy_Source__c] = Master_Policy_Source , --- needs to be checked
                            [Policy_Status__c] = Policy_Status ,
                            [Premium_Original__c] = Premium__Original_ ,
                            [Premium_USD__c] = Premium__USD_ ,
                            [Product_Department_Name__c] = Product_Department_Name ,
                            [Section_Detail_Name__c] = NULL ,
                            [Underwriter_Name__c] = NULL ,
                            [Underwriting_Year__c] = NULL ,
                            [Decs_Policy_Branch__c] = Branch_Name
                    FROM    SRC_SF.dbo.tmp_Rep21_Final rep21
                            INNER JOIN ( SELECT EDW_Id__c ,
                                                Id
                                         FROM   SRC_SF.dbo.EDW_Master__c
                                       ) masters ON masters.EDW_Id__c = rep21.Master_Policy_Number COLLATE DATABASE_DEFAULT
                    WHERE   Policy_Number <> Master_Policy_Number
                    ORDER BY Master_Policy_Number ,
                            Policy_Number;



----------------- Code ends Here
            EXEC ETL.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage4' 

        END TRY



        BEGIN CATCH
            EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END


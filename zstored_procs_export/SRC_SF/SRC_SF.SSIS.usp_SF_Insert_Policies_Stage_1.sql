-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_Policies_Stage_1


CREATE PROCEDURE [SSIS].[usp_SF_Insert_Policies_Stage_1]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_INSERT_POLICIES_Stage_1
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\06_SF_INSERT_POLICIES stage 1.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:
* 05/30/2014	TQ		Added distinct to select and data fix
* 08/08/2016	TQ		Removed Lloyds Delete

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Insert_Policies_Stage_1'


TRUNCATE TABLE [SRC_SF].[dbo].[Opportunity_Load]



ALTER TABLE [SRC_SF].[dbo].[Opportunity_Load] ALTER COLUMN AccountID nchar(50)

ALTER TABLE [SRC_SF].[dbo].[Opportunity_Load] ALTER COLUMN [Insured__c] nchar(50)

ALTER TABLE [SRC_SF].[dbo].[Opportunity_Load] ALTER COLUMN [Originating_Broker_Firm__c] nchar(50)



INSERT INTO [SRC_SF].[dbo].[Opportunity_Load]
           ([Id]
           ,[Error]
           ,[AccountId]
           ,[Amount]
           ,[Attachment_Point_Org_del__c]
           ,[Attachment_Point_USD__c]
           ,[AW_Branch_2__c]
           ,[AW_Branch__c]
           ,[AW_Claims_Count__c]
           ,[AW_Claims_USD__c]
           ,[AW_Region2__c]
           ,[AW_Region__c]
           ,[Campaign__c]
           ,[Cloned_Opportunity__c]
           ,[CloseDate]
           ,[Degree__c]
           ,[Description]
           ,[EMail_UA_Submission_Details__c]
           ,[Expiry_Date__c]
           ,[ForecastCategoryName]
           ,[Genius_ID__c]
           ,[Inception_Date__c]
           ,[Insured__c]
           ,[Issuing_Company__c]
           ,[LeadSource]
           ,[Main_Competitors__c]
           ,[Name]
           ,[NextStep]
           ,[Occurance_Limit_Org_del__c]
           ,[Occurrence_Limit__c]
           ,[Original_Currency__c]
           ,[Originating_Broker_Firm__c]
           ,[OwnerId]
           ,[Part_Of_Org_del__c]
           ,[Part_of_USD__c]
           ,[Policy_Number__c]
           ,[Policy_Status__c]
           ,[Policy_Type__c]
           ,[Potential_Premium_USD__c]
           ,[Pricebook2Id]
           ,[Product_Line__c]
           ,[Reason_Lost__c]
           ,[Selected_UA_Email_2__c]
           ,[Selected_UE_Email__c]
           ,[StageName]
           ,[Sub_Product__c]
           ,[Target_Expiry_Date__c]
           ,[Target_Inception_Date__c]
           ,[Target_Premium_USD__c]
           ,[Type]
           ,[UA__c]
           ,[US_Business_Type__c]
           ,[UW_Name__c]
           ,[Wholesale_Broker_Firm__c])
     
select distinct --top 1 
           Id = null,
           Error = null,
           AccountId = 'genius_id__c:' + broker_code + 'B', -- lookup
           Amount = [premium (usd)],
           Attachment_Point_Org_del__c = null,
           Attachment_Point_USD__c = [occurrence attachment (usd)],
           AW_Branch_2__c = null,
           AW_Branch__c = branch,
           AW_Claims_Count__c = [claims count],
           AW_Claims_USD__c = [gross loss & alae paid (usd)],
           AW_Region2__c = branch_group,
           AW_Region__c = branch_group,
           Campaign__c = null,
           Cloned_Opportunity__c = null,
           CloseDate = inception_date,
           Degree__c = null,
           Description = null,
           EMail_UA_Submission_Details__c = 'false',
           Expiry_Date__c = expiry_date,
           ForecastCategoryName = null,
           Genius_ID__c = policy_number,
           Inception_Date__c = inception_date,
           Insured__c = 'genius_id__c:' + assured_code + 'A', -- lookup
           Issuing_Company__c = insurer_name,
           LeadSource = null,
           Main_Competitors__c = null,
           [Name] = assured_name,
           NextStep = null,
           Occurance_Limit_Org_del__c = null,
           Occurrence_Limit__c = [occurrence limit (usd)],
           Original_Currency__c = null,
           Originating_Broker_Firm__c = case when original_broker_code is null then null when ltrim(rtrim(original_broker_code)) = '' then null else 'genius_id__c:' + original_broker_code + 'B' end, -- lookup,
           OwnerId = ownerid,
           Part_Of_Org_del__c = null,
           Part_of_USD__c = [occurrence part of (usd)],
           Policy_Number__c = policy_number,
           Policy_Status__c = policy_status,
           Policy_Type__c = policy_record_type,
           Potential_Premium_USD__c = [estimated premium (usd)],
           Pricebook2Id = null,
           Product_Line__c = product_department_name,
           Reason_Lost__c = null,
           Selected_UA_Email_2__c = null,
           Selected_UE_Email__c = null,
           StageName = stage,
           Sub_Product__c = case when Product_Department_Name in ( 'airlines','aerospace','general aviation' ) then Product_Department_Name else lob end, -- lob
           Target_Expiry_Date__c = expiry_date,
           Target_Inception_Date__c = inception_date,
           Target_Premium_USD__c = [estimated premium (usd)],
           [Type] = null, --?
           UA__c = null,
           US_Business_Type__c = us_business_type,
           UW_Name__c = uw_name,
           Wholesale_Broker_Firm__c = null
--select top 1 *
--into src_sf.dbo.opportunity_load_test
from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
--where policy_number = 'P019172/001'

-- dedupe
update opp
set insured__c= 'genius_id__c:'+al1.genius_id__c

 from [SRC_SF].[dbo].[Opportunity_Load] opp
inner join [SRC_SF].[dbo].[Account_Load_1] al1
on al1.genius_id__c_old = ltrim(rtrim(REPLACE(insured__c,'genius_id__c:','')))   collate database_default


-- fix inactive users
update ol 
set ownerid = Case when IsActive = 'false' then '00570000000oNazAAE' else OwnerId end
from SRC_SF.dbo.Opportunity_Load ol
inner join SRC_SF.dbo.[user] ss
on ol.OwnerId = ss.Id

-- data fixes
delete from [SRC_SF].[dbo].[Opportunity_Load]
where Genius_ID__c = 'SP006046/009A'
and AW_Branch__c = 'AWAC RE London Branch'

delete from [SRC_SF].[dbo].[Opportunity_Load]
where Genius_ID__c = 'SP014640/005A'
and StageName = 'Prospecting'

-- data fix 10/13/2015
delete from [SRC_SF].[dbo].[Opportunity_Load]
where Genius_ID__c = 'SP019282/002A'
and StageName = 'Prospecting'

delete ol 
from src_sf.dbo.Opportunity_Load ol
left outer join SRC_SF.dbo.Account acc
on acc.Genius_ID__c = ltrim(rtrim(replace(Insured__c ,'genius_id__c:',''))) -- 33961 inner
where acc.Genius_ID__c is null

UPDATE src_sf.dbo.Opportunity_Load
SET Expiry_Date__c = '2017-09-30 00:00:00.000'
WHERE Genius_ID__c = 'S001-3497/2052780'


EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Insert_Policies_Stage_1' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END


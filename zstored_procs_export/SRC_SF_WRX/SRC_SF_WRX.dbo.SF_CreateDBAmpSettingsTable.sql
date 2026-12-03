-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_CreateDBAmpSettingsTable

Create PROCEDURE [dbo].SF_CreateDBAmpSettingsTable
AS

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME='DBAmpSettings')
begin
   Drop table DBAmpSettings
end

Create Table DBAmpSettings
(MinimumLongSize int, 
BulkApiPoll int, 
BulkApiTimeout int, 
UseUtc bit, 
MaxBase64Size int, 
NetworkReceiveTimeout int, 
MetadataOverride nvarchar(max), 
TriggerUserEmail bit, 
TriggerAutoResponseEmail bit, 
TriggerOtherEmail bit, 
UseDefaultAssignment bit, 
ConvertCurrency bit, 
ToLabel bit, 
VersionDate date)

Insert Into DBAmpSettings (MinimumLongSize, BulkApiPoll, BulkApiTimeout, UseUtc, MaxBase64Size, NetworkReceiveTimeout, MetadataOverride, TriggerUserEmail, TriggerAutoResponseEmail, TriggerOtherEmail, UseDefaultAssignment, ConvertCurrency, ToLabel, VersionDate) 
Values(500, 60, 3600, 0, 0, 2400, '', 0, 0, 0, 0, 0, 0, null)


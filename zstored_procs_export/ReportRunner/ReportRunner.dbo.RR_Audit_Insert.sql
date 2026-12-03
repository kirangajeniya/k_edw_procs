-- Database: ReportRunner
-- Schema: dbo
-- Procedure: RR_Audit_Insert


CREATE PROC [dbo].[RR_Audit_Insert]
@hostname varchar(30),
@username varchar(50),
@description varchar(400),
@updateType varchar(30)
AS
 
Insert INTO [ReportRunner].[dbo].[Audit]
(hostname, username, description, updateType)
Values(@hostname, @username, @description, @updateType)


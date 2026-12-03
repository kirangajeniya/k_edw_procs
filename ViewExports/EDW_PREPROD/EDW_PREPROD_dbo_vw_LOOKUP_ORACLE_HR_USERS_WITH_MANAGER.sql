
CREATE VIEW [dbo].[vw_LOOKUP_ORACLE_HR_USERS_WITH_MANAGER]
AS

SELECT employee.EmployeeId,
       employee.SupId,
       lower(employee.EmployeeEmail) as EmployeeEmail,
       employee.EmployeeFirstName,
       employee.[Known As],
       employee.EmployeeLastName,
       employee.EmployeeJobTitle,
       employee.[User Name],
       employee.[User Name] collate SQL_Latin1_General_CP1_CI_AS as [User Name Alt Collation] ,
       employee.[EmployeeFirstName] + ' ' + employee.EmployeeLastName collate SQL_Latin1_General_CP1_CI_AS as [Full Name Alt Collation] ,
       employee.EmployeePositionBusinessTitle,
       employee.LocationName,
       employee.[Reporting Branch Office],
       employee.CompanyName,
       employee.[Business Unit Name],
       employee.DepartmentCode,
       employee.DepartmentName,
       employee.Status,
       employee.EmployeeHireDate,
       employee.EmployeeTerminationDate,
       employee.EmployeeLastUpdate,
       lower(manager.EmployeeEmail) collate Latin1_General_CI_AI as manageremail,
       manager.EmployeeFirstName as managerfirstname,
       manager.[Known As] as managerknownas,
       manager.EmployeeLastName as managerlastname,
       manager.EmployeeJobTitle as managerjobtitle,
       manager.[User Name] as managerusername,
       manager.EmployeePositionBusinessTitle as managerpositionbusinesstitle,
       manager.LocationName as managerlocationname,
       manager.[Reporting Branch Office] as managerreportingbranchoffice,
       manager.CompanyName as managercompanyname,
       manager.[Business Unit Name] as managerbusinessunitname,
       manager.DepartmentCode as managerdepartmentcode,
       manager.DepartmentName as managerdepartmentname
  FROM EDW_PREPROD.dbo.LOOKUP_ORACLE_HR_USERS employee
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_ORACLE_HR_USERS manager
          ON employee.supid = manager.employeeid





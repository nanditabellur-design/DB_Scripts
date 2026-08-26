

IF object_ID(N'[dbo].[sp_SaveRoleResourceActionPermissions]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SaveRoleResourceActionPermissions]
GO
Create   Procedure [dbo].[sp_SaveRoleResourceActionPermissions]
(
	@RoleId int,
	@ResourceActionPermissions nvarchar(max),
	@CreatedBy int,
	@CreatedDate datetime
)
AS
BEGIN
SET NOCOUNT ON;


	Delete From ResourceActionPermission where RoleId = @RoleId

	INSERT INTO ResourceActionPermission (RoleId, ResourceActionId, IsActive, CreatedBy, CreatedDate, UpdatedBy, UpdatedDate, IsDeleted)
	SELECT @RoleId, value, 1, @CreatedBy, @CreatedDate, @CreatedBy, @CreatedDate, 0 FROM STRING_SPLIT (@ResourceActionPermissions , ',')

  
END
GO


IF object_ID(N'[dbo].[sp_ChnageTermOfStudentsForClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ChnageTermOfStudentsForClass]
GO
Create   Procedure [dbo].[sp_ChnageTermOfStudentsForClass]
(

@CurrentClassAcademicYearTermId int,
@NextClassAcademicYearTermId int,
@CreatedBy int  
)
as
BEGIN

Declare @StudentId int
Declare @StudentClassEnrolmentId int
Declare @Name varchar(512)
Declare @NiepidClassId int

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	DECLARE StudentClassEnrolmentCursor cursor FOR SELECT sce.Id, StudentId  FROM StudentClassEnrolment sce
													JOIN Student s on s.Id = sce.StudentId
													Where sce.ClassAcademicYearTermId = @CurrentClassAcademicYearTermId AND sce.IsCurrentActive = 1 AND
														s.IsActive = 1 AND s.IsDeleted = 0
													
	OPEN StudentClassEnrolmentCursor
	FETCH NEXT FROM StudentClassEnrolmentCursor INTO @StudentClassEnrolmentId, @StudentId
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId,IsCurrentActive, 
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					Values(@StudentId, @NextClassAcademicYearTermId, 1, @CreatedBy, GETDATE(),@CreatedBy, GETDATE(),0)

			UPDATE StudentClassEnrolment set IsCurrentActive = 0 where Id = @StudentClassEnrolmentId
				
		FETCH NEXT FROM StudentClassEnrolmentCursor INTO @StudentClassEnrolmentId, @StudentId

		END
		CLOSE StudentClassEnrolmentCursor
	DEALLOCATE StudentClassEnrolmentCursor 
	   	 

END
GO


IF object_ID(N'[dbo].[sp_GetSchoolUsers]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolUsers]
GO
Create   Procedure [dbo].[sp_GetSchoolUsers]
(
@SchoolId int,
@RoleName nvarchar(512) = null
)
as

Begin

select  COUNT(*) OVER() AS TotalRecords,s.Id,s.FirstName,s.LastName,s.Email,s.Phone,s.SchoolId, 
rr.Id RoleId,rr.Name RoleName,s.EmailConfirmed from AspNetUsers s
join UserRoles r on s.Id = r.UserId
join Role rr on r.RoleId = rr.Id
where s.SchoolId = @SchoolId and (rr.Name = @RoleName OR @RoleName is null) AND IsNull(s.IsDeleted, 0) = 0 
End
GO


IF object_ID(N'[dbo].[sp_PromoteStudnetsAcademicYear]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_PromoteStudnetsAcademicYear]
GO

Create   Procedure [dbo].[sp_PromoteStudnetsAcademicYear]
(
@StudentClasses dbo.StudentClassTable READONLY,
@CreatedBy int
)
as
BEGIN

Declare @StudentId int
Declare @ClassAcademicYearTermId int
Declare @Remark varchar(1024)
Declare @Name varchar(512)
Declare @NiepidClassId int
DECLARE @ParentId int;
DECLARE @InsertedId int;

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	DECLARE StudentClassCursor cursor FOR SELECT StudentId, ClassAcademicYearTermId, Remark FROM @StudentClasses 
	OPEN StudentClassCursor
	FETCH NEXT FROM StudentClassCursor INTO @StudentId, @ClassAcademicYearTermId, @Remark
		WHILE @@FETCH_STATUS = 0
		BEGIN
				DECLARE @ParentIdTable TABLE (Id int);

				-- Get current ID and store in the parent id for log 
				SELECT @ParentId = Id 
				FROM StudentClassEnrolment 
				WHERE StudentId = @StudentId AND IsCurrentActive = 1;

				UPDATE StudentClassEnrolment SET IsCurrentActive = 0, UpdatedBy=@CreatedBy, UpdatedDate = GETDATE() 
								Where StudentId = @StudentId

				INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId,Remark,IsCurrentActive, 
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					OUTPUT inserted.Id INTO @ParentIdTable(Id)
					Values(@StudentId, @ClassAcademicYearTermId,@Remark, 1, @CreatedBy, GETDATE(),@CreatedBy, GETDATE(),0)

				SELECT @InsertedId = Id FROM @ParentIdTable

				INSERT INTO StudentClassEnrolmentHistory
				(ParentId, StudentClassEnrolmentId, StudentId, ClassAcademicYearTermId, Remark, IsCurrentActive, 
				 CreatedBy, CreatedDate, UpdatedBy, UpdatedDate, IsDeleted, Activity, HistoryCreatedDate, HistoryUpdatedBy)
				SELECT 
					@ParentId, @InsertedId, StudentId, ClassAcademicYearTermId, Remark, IsCurrentActive, 
					CreatedBy, CreatedDate, UpdatedBy, UpdatedDate, IsDeleted, 'ACDMC YR CHANGE', GETDATE(), @CreatedBy
				FROM StudentClassEnrolment WHERE Id = @InsertedId;

			FETCH NEXT FROM StudentClassCursor INTO @StudentId, @ClassAcademicYearTermId, @Remark

		END
		CLOSE StudentClassCursor
	DEALLOCATE StudentClassCursor 
	   	 
	

END
GO


IF object_ID(N'[dbo].[sp_CheckAadharDuplicate]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_CheckAadharDuplicate]
GO

Create   Procedure [dbo].[sp_CheckAadharDuplicate]
(
    @Aadhar nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
      IF Exists (Select 1 from Student where Aadhar = @Aadhar and (ISNULL(@SchoolId,'') = '' OR SchoolId = @SchoolId) )
	    Begin
		Return 1
		End
	  Else If Exists(Select 1 from Family where AadharNumber = @Aadhar)
	    Begin
		Return 1
		End
	  Else IF Exists(Select 1 from Educator where Aadhar = @Aadhar and (ISNULL(@SchoolId,'') = '' OR SchoolId = @SchoolId))
	    Begin
		Return 1
		End
	  Else
	    Return 0
END
GO


IF object_ID(N'[dbo].[sp_GetSchoolsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolsById]
GO
Create   Procedure [dbo].[sp_GetSchoolsById]
(
@Id int
)
as
Begin

select s.*, ay.Id as CurrentAcademicYearId, ay.Name as CurrentAcademicYearName  From School s
--s.Id,s.Name,st.Name StateName,d.Name DistrictName, c.Name City,s.Phone,s.IsActive from School s
join State_LookUp st on st.Id = s.StateId
join District_LookUp d on s.DistrictId = d.Id
join City_LookUp c on s.CityId = c.Id
Left JOIN AcademicYear ay on ay.SchoolId = s.Id AND ay.IsCurrentActive = 1
Where --s.IsActive = 1 and
s.Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_InsertUserRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertUserRole]
GO
Create   Procedure [dbo].[sp_InsertUserRole]
(
@Id int,
@UserId int,
@RoleId int,
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)

as 
BEGIN
INSERT INTO UserRoles(UserId,RoleId,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate)
VALUES (@UserId,@RoleId,1,@CreatedBy,GETDATE(),@UpdatedBy,GETDATE())

Set @Id = SCOPE_IDENTITY()
Select @Id

END
GO


IF object_ID(N'[dbo].[sp_ChangeTempPassword]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ChangeTempPassword]
GO
Create   Procedure [dbo].[sp_ChangeTempPassword]
(
@Username nvarchar(256),
@PasswordHash nvarchar(max)
)

as

BEGIN

Update u Set 
	u.TempPasswordHash = @PasswordHash, 
	u.LastPasswordChangeDate = GETDATE(), 
	u.IsActive=1, 
TwoFactorEnabled = u.TwoFactorEnabled FROM AspNetUsers u
Where UserName = @Username  and IsDeleted = 0

Select top 1 Id from AspNetUsers where UserName = @Username  and IsActive = 1 and IsDeleted = 0

END
GO


IF object_ID(N'[dbo].[sp_GetSchools]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchools]
GO
--exec sp_GetSchools null,2,25,null,null
Create   Procedure [dbo].[sp_GetSchools]
(
@Filter varchar(512) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'desc',
@Status bit = true,
@SchoolId int = 0
)
as
Begin
SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' +Trim(@Filter) + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

select COUNT(*) OVER() AS TotalRecords,
    s.Id,s.Name,st.Id StateId,st.Name StateName,d.Id DistrictId,d.Name DistrictName, c.Id CityId, c.Name CityName,
	t.Id TalukId,t.Name TalukName,	s.Address1,s.Address2,s.Locality,s.Pincode,s.CreatedDate, --u.FirstName + ' ' + u.LastName CreatedBy,
	ct.Id CountryId, ct.Name CountryName,s.Phone,s.IsActive from School s
	join State_LookUp st on st.Id = s.StateId
	join City_LookUp c on c.Id = s.CityId 
	join District_LookUp d on d.Id = s.DistrictId
	join Taluk_LookUp t on t.Id = s.TalukId
	join Country_LookUp ct on ct.Id = s.CountryId
	Where IsNull(s.IsDeleted, 0) = 0   And 
	IsNull(s.IsActive, 1) = @Status AND
	(IsNULL(@SchoolId, 0) = 0 OR s.Id = @SchoolId) AND
	(@condition = '%%' OR s.Name Like  @condition OR s.Phone Like @condition OR 
	      --s.Address1 Like @condition OR s.Address2 Like @condition OR 
		  st.Name Like @condition OR 
	     c.Name Like @condition OR 
		 --d.Name Like @condition OR t.Name Like @condition OR ct.Name Like @condition OR
		  s.Pincode Like @condition 
		  --OR s.Locality Like @condition
		  )
	ORDER BY
 	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN s.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN s.Id END desc,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN s.Name END,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN s.Name END desc,
	CASE WHEN @SortBy = 'State' and @SortDirection = 'asc' THEN st.Name END,
	CASE WHEN @SortBy = 'State' and @SortDirection = 'desc' THEN st.Name END desc,
	CASE WHEN @SortBy = 'District' and @SortDirection = 'asc' THEN d.Name END,
	CASE WHEN @SortBy = 'District' and @SortDirection = 'desc' THEN d.Name END desc,
	CASE WHEN @SortBy = 'City' and @SortDirection = 'asc' THEN c.Name END,
	CASE WHEN @SortBy = 'City' and @SortDirection = 'desc' THEN c.Name END desc,
	CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'asc' THEN t.Name END,
	CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'desc' THEN t.Name END desc,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'asc' THEN s.Phone END,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'desc' THEN s.Phone END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN s.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN s.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN s.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN s.CreatedDate END desc

	OFFSET (@PageNumber-1)*@PageSize ROWS
	FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertUser]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertUser]
GO
Create   Procedure [dbo].[sp_InsertUser]
(
@Id int,
@FirstName nvarchar(256),
@LastName nvarchar(256),
@Email nvarchar(512),
@Phone varchar(20),
@PasswordHash nvarchar(max),
@SchoolId int,
@LastLoginDate datetime null,
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime,
@TempPasswordHash nvarchar(max) = null
)
as
BEGIN
Declare @UserId int

  -- Insert User Data ---
	 Insert into AspNetUsers(
	    FirstName,
		LastName,
		Email,
		Phone,
		PasswordHash,
		SchoolId,
		LastLoginDate,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		EmailConfirmed,
	    TwoFactorEnabled,
		LockoutEnabled,
		AccessFailedCount,
		UserName,
		PasswordExpired,
		IsDeleted
	 )
	 values
	 (
	    @FirstName,
		@LastName,
		@Email,
		@Phone,
		@PasswordHash,
		@SchoolId,
		@LastLoginDate,
		@IsActive,
		@CreatedBy,
		GETDATE(),
		@UpdatedBy,
		GETDATE(),
		0,
	    1,
		0,
		0,
		@Email,
		0,
		0
	 )

	 Set @UserId = SCOPE_IDENTITY()
	 Select @UserId
END
GO


IF object_ID(N'[dbo].[sp_ChangePassword]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ChangePassword]
GO
Create   Procedure [dbo].[sp_ChangePassword]
(
@Username nvarchar(256),
@PasswordHash nvarchar(max)
)

as

BEGIN

Update u Set 
	u.PasswordHash = @PasswordHash, 
	u.LastPasswordChangeDate = GETDATE(), 
	u.IsActive=1, 	
TwoFactorEnabled = u.TwoFactorEnabled,
u.TempPasswordHash = null FROM AspNetUsers u
Where UserName = @Username  and IsDeleted = 0

 

Select top 1 Id from AspNetUsers where UserName = @Username  and IsActive = 1 and IsDeleted = 0

END
GO


IF object_ID(N'[dbo].[sp_GetSchoolOtherById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolOtherById]
GO
Create   Procedure [dbo].[sp_GetSchoolOtherById]
(
@Id int = null
)
as
Begin

select s.Name,s.Id SchoolId,s.SchoolEmail,s.SchoolWebsite,s.BoysCount,s.GirlsCount,
a.AffiliationId,a.Other AffiliationOther,al.Name AffiliationName,
c.CertificationId,c.Other CertificationOther, cl.Name CertificationName,
f.FacilityId,f.Other FacilityOther, fl.Name FacilityName, 
g.GrantId, g.Other GrantsOther, gl.Name GrantsName 
from school s
join school_affiliations a on s.Id = a.SchoolId
join school_certifications c on s.Id = c.SchoolId
join School_Facilities f on s.Id = f.SchoolId
join School_Grants g on s.Id = g.SchoolId
join Affiliation_LookUp al on a.AffiliationId = al.Id
join Certification_LookUp cl on c.CertificationId = cl.Id
join Facilities_LookUp fl on f.FacilityId = fl.Id
join Grants_LookUp gl on g.GrantId = gl.Id
Where s.Id = @Id

End
GO


IF object_ID(N'[dbo].[sp_InsertTeacher]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertTeacher]
GO

Create   Procedure [dbo].[sp_InsertTeacher]
(
    @Id int,
	@FirstName nvarchar(256),
	@LastName nvarchar(256),
    @SchoolId int,
    @GenderId int,
	@Qualification int,
    @Address1 nvarchar(512),
    @Address2 nvarchar(512),
    @Locality int,
    @CityId int,
    @TalukId int,
    @DistrictId int,
    @StateId int,
    @CountryId int,
    @Pincode nvarchar(10),
	@Phone nvarchar(20),
	@Email nvarchar(512),
	@TeacherTypeId int,
	@TeacherCertificationUrl nvarchar(512),
	@RCICertificationUrl nvarchar(512),
	@Experience int,
	@TrainingAndDevelopment nvarchar(max),
	@IsAdmin bit,
	@Aadhar nvarchar(max),
	@AadharFrontUrl nvarchar(max),
	@AadharBackUrl nvarchar(max),
    @IsActive bit,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
        -- Insert Teacher Data --
        INSERT INTO Educator(
		    Name,
            FirstName,
			LastName,
		    SchoolId,
            GenderId,
			Qualification,
            Address1,
            Address2,
            Locality,
            CityId,
            TalukId,
            DistrictId,
            StateId,
            CountryId,
            Pincode,
			Phone,
			Email,
			TeacherTypeId,
			TeacherCertificationUrl,
			RCICertificationUrl,
			Experience,
			TrainingAndDevelopment,
			IsAdmin,
			Aadhar,
			AadharFrontUrl,
			AadharBackUrl,
            IsActive,
            CreatedBy,
            CreatedDate,
            UpdatedBy,
            UpdatedDate,
			IsDeleted
        )
        VALUES
        (
		    @FirstName + ' ' + @LastName,
		    @FirstName,
			@LastName,
            @SchoolId,
            @GenderId,
			@Qualification,
            @Address1,
            @Address2,
            @Locality,
            @CityId,
            @TalukId,
            @DistrictId,
            @StateId,
            @CountryId,
            @Pincode,
			@Phone,
			@Email,
			@TeacherTypeId,
			@TeacherCertificationUrl,
			@RCICertificationUrl,
			@Experience,
			@TrainingAndDevelopment,
			@IsAdmin,
			@Aadhar,
			@AadharFrontUrl,
			@AadharBackUrl,
            @IsActive,
            @CreatedBy,
            @CreatedDate,
            @UpdatedBy,
            @UpdatedDate,0
        )
        SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_BaseLineAssessmentReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_BaseLineAssessmentReport]
GO
Create   Procedure [dbo].[sp_BaseLineAssessmentReport](
	@ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
)As
Begin    
	select BA.AcademicYear,Br.Name As ResponseName, count(BA.ResponseId) As [Count],BR.GroupId,BR.DisplayOrder  from BA_Response BR
	join Student_BA_Assessment BA  On  BR.Id = BA.ResponseId
	where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
								 Where SH.StudentId = BA.StudentId  
								 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
								 And SH.SchoolId = @SchoolId
								 And (@ClassId = 0 Or SH.ClassId = @ClassId)
								 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
	And (@StudentId = 0 Or  BA.StudentId = @StudentId)  
	And BA.AcademicYear Is Not Null 
	And (@AcademicYear = '0' Or  BA.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
	And IsNull(BA.TermId,0) > 0
	Group By BA.AcademicYear, BR.Name,BR.GroupId,BR.DisplayOrder
	Order By BA.AcademicYear,BR.GroupId,BR.DisplayOrder

End
GO


IF object_ID(N'[dbo].[sp_GetSchoolIdForFamily]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolIdForFamily]
GO

Create   Procedure [dbo].[sp_GetSchoolIdForFamily]
(
	@familyId int
)
AS
BEGIN   
   Select  top 1 s.SchoolId from Family f
				JOIN Family_Student_Mapping fsm ON fsm.FamilyId = f.Id
				JOIN Student s ON s.Id = fsm.StudentId
   where f.Id = @familyId
END
GO


IF object_ID(N'[dbo].[sp_InsertTaluk]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertTaluk]
GO


-- Create Stored Procedure for Inserting Taluk
Create   Procedure [dbo].[sp_InsertTaluk]
(
	@Id int,
    @Name nvarchar(512),
    @DistrictId int,
    @IsActive bit,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    INSERT INTO Taluk_LookUp
    (
        Name,
        DistrictId,
        IsActive,
        CreatedBy,
        CreatedDate,
        UpdatedBy,
        UpdatedDate,
        IsDeleted
    )
    VALUES
    (
        @Name,
        @DistrictId,
        1,
        @CreatedBy,
        GETDATE(),
        @UpdatedBy,
        GETDATE(),
        0
    )
    
    SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_AreaWiseWeightageReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_AreaWiseWeightageReport]
GO
Create   Procedure [dbo].[sp_AreaWiseWeightageReport]
(
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
)As
Begin
	Select SG.AreaId,Count(SG.GoalTaskId) As [Total],
	Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
	From Student_Goal SG
	where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
								 Where SH.StudentId = SG.StudentId  
								 And (@AcademicYear = '0' Or SH.AcademicYear = @AcademicYear)
								 And SH.SchoolId = @SchoolId
								 And (@ClassId = 0 Or SH.ClassId = @ClassId)
								 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
	And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
	And SG.AcademicYear Is Not Null 
	And (@AcademicYear = '0' Or  SG.AcademicYear = @AcademicYear)
	Group By SG.AreaId
End
GO


IF object_ID(N'[dbo].[sp_GetSchoolEmailTemplates]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolEmailTemplates]
GO
Create   Procedure [dbo].[sp_GetSchoolEmailTemplates]
(
@Id int = 1
)
as

Begin
Select s.TemplateId,s.SchoolId,e.TemplateName,e.Subject,e.EmailContent,s.CreatedDate,s.CreatedBy
,s.UpdatedBy,s.UpdatedDate,s.IsActive,s.IsDeleted
from School_EmailTemplate s
join EmailTemplate e on e.Id = s.TemplateId
Where s.IsActive = 1 and s.IsDeleted = 0 
and s.SchoolId= @Id
End
GO


IF object_ID(N'[dbo].[sp_InsertStudentTherapies]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentTherapies]
GO
Create   Procedure [dbo].[sp_InsertStudentTherapies]
(
@StudentId int,
@StudentTherapyType dbo.StudentTherapyTable READONLY,
@CreatedBy int
)
as
BEGIN

Declare @count varchar(512);
Declare @academicyear nvarchar(25);
Declare @classAcademicYearTermId int;
  -- Insert School Users Data ---

   select @count = Count(*) from @StudentTherapyType
   select @academicyear = academicyear from Student where id = @StudentId;
   SELECT @classAcademicYearTermId=classAcademicYearTermId FROM StudentClassEnrolment Where StudentId = @StudentId AND IsCurrentActive = 1


  if( @count > 0)
  Begin
  print 'insert'
	 Insert into StudentTherapy(
	    StudentId,
		TherapyId,
		TherapyDate,
		NumberOfStudentSessions,
		NumberOfParentSessions,
		Goal,
		Observation,
		Outcome,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		IsDeleted,
		AcademicYear,
		ClassAcademicYearTermId
	 )

     Select 
	    @StudentId,
		TherapyId,
		TherapyDate,
		NumberOfStudentSessions,
		NumberOfParentSessions,
		Goal,
		Observation,
		Outcome,
		1,
		CreatedBy,
		GetDate(),
		CreatedBy,
		GetDate(),
		0,
		@academicyear,
		@classAcademicYearTermId
	 from @StudentTherapyType

	

	select  COUNT(*) OVER() AS TotalRecords, 
	s.Id,
	s.StudentId,
		s.TherapyId,
		s.TherapyDate,
		s.NumberOfStudentSessions,
		s.NumberOfParentSessions,
		s.Goal,
		s.Observation,
		s.Outcome,
		s.IsActive,r.TherapyName, s.ClassAcademicYearTermId from StudentTherapy s
	join Therapy_Lookup r on s.TherapyId = r.Id
End
END
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerReport]
GO
Create   Procedure [dbo].[sp_ActivityTrackerReport](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
) As
Begin
If ( @ReportType = 'Area') 
	Begin
		Select SG.AcademicYear, SG.AreaId,Count(SG.GoalTaskId) As [Total],
			Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
			From Student_Goal SG
			where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
										 Where SH.StudentId = SG.StudentId  
										 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
										 And SH.SchoolId = @SchoolId
										 And (@ClassId = 0 Or SH.ClassId = @ClassId)
										 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
			And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
			And SG.AcademicYear Is Not Null 
			And (@AcademicYear = '0' Or  SG.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
			And (@TermId = 0 Or SG.TermId = @TermId)
		Group By SG.AcademicYear,SG.AreaId
	End
Else If(@ReportType = 'All')
	Begin
		Select SG.AcademicYear,Count(SG.GoalTaskId) As [Total],
			Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
			From Student_Goal SG
			where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
										 Where SH.StudentId = SG.StudentId  
										 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
										 And SH.SchoolId = @SchoolId
										 And (@ClassId = 0 Or SH.ClassId = @ClassId)
										 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
			And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
			And SG.AcademicYear Is Not Null 
			And (@AcademicYear = '0' Or  SG.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
			And (@TermId = 0 Or SG.TermId = @TermId)
		Group By SG.AcademicYear
	End
End
GO


IF object_ID(N'[dbo].[sp_GetSchoolDocs]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolDocs]
GO
Create   Procedure [dbo].[sp_GetSchoolDocs]
(
@Id int 
)
as

Begin
Select * from School_Documents where SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_InsertStudentMedicalData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentMedicalData]
GO

Create   Procedure [dbo].[sp_InsertStudentMedicalData]
(
    @StudentId int,
	@DocumentTypeId int,
	@DocumentDate datetime,
	@DocumentUrl nvarchar(max), 
	@DocumentName nvarchar(512),
	@IsActive bit,
	@CreatedDate datetime,
	@CreatedBy int,
	@UpdatedBy int,
	@UpdatedDate datetime
)
AS
BEGIN
	  Insert Into Student_Medical_Documents(
	  StudentId,
	  DocumentTypeId,
	  DocumentDate,
	  DocumentUrl,
	  DocumentName,
	  IsActive,
	  isdeleted,
	  CreatedDate,
	  CreatedBy,
	  UpdatedBy,
	  UpdatedDate)
	  VALUES
	  (
		@StudentId,
		@DocumentTypeId,
		@DocumentDate,
		@DocumentUrl,
		@DocumentName,
		@IsActive,
		0,
		@CreatedDate,
		@CreatedBy,
		@UpdatedBy,
		@UpdatedDate
	)
	select SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressYearlyRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressYearlyRpt]
GO
Create   Procedure [dbo].[sp_ActivityTrackerProgressYearlyRpt]
(
@StudentId int,
--@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN



DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int,AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AcademicYear NVARCHAR(25)
Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select sce.ClassAcademicYearTermId FROM StudentClassEnrolment sce 
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where sce.StudentId = @StudentId 
		   AND ay.Name = @AcademicYear and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where StudentId = @StudentId 
										AND ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentAcademicYearCursor cursor FOR Select Distinct(ay.Name) FROM StudentClassEnrolment sce 
															JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
															JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
															Where sce.StudentId = @StudentId
	OPEN StudentAcademicYearCursor
	FETCH NEXT FROM StudentAcademicYearCursor INTO @AcademicYear
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO @ActivityTrackerProgress (Id, AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						EXEC sp_ActivityTrackerProgressTermRpt @StudentId, @AcademicYear;

			Delete FROM @ActivityTrackerProgress where IsTotal = 0

				
				
			FETCH NEXT FROM StudentAcademicYearCursor INTO @AcademicYear

		END
		CLOSE StudentAcademicYearCursor
	DEALLOCATE StudentAcademicYearCursor 


	SELECT * FROM @ActivityTrackerProgress
END
GO


IF object_ID(N'[dbo].[sp_GetSchoolComplianceDocumentTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolComplianceDocumentTypes]
GO
Create   Procedure [dbo].[sp_GetSchoolComplianceDocumentTypes]
As
Begin
  Select
	Id,
	Name
  From dbo.School_Compliance_Document_Types
  Where IsActive = 1
  Order By DisplayOrder Asc;
End
GO


IF object_ID(N'[dbo].[sp_InsertStudentIntervention]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentIntervention]
GO

Create   Procedure [dbo].[sp_InsertStudentIntervention]
(
    @Id int,
	@StudentId int,
	@InterventionDate datetime,
	@OutCome nvarchar(max),
	@CreatedBy int,
		@AcademicYear nvarchar(20)
)
as
BEGIN
    Declare @InteventionId  int;
	Declare @classAcademicYearTermId int;
	SELECT @classAcademicYearTermId=classAcademicYearTermId FROM StudentClassEnrolment Where StudentId = @StudentId AND IsCurrentActive = 1
	Insert Into StudentIntervention
	(
	  StudentId,
	  InterventionDate,
	  Outcome,
	  CreatedBy,
	  CreatedDate,
	  UpdatedBy,
	  UpdatedDate,
	  IsDeleted,
	  AcademicYear,
	  ClassAcademicYearTermId
	)
	Values
	(
	  @StudentId,
	  @InterventionDate,
	  @OutCome,
	  @CreatedBy,
	  GetDate(),
	  @CreatedBy,
	  GetDate(),
	  0,
	  @AcademicYear,
	  @classAcademicYearTermId
	);
	 Set @InteventionId = SCOPE_IDENTITY()
	 Select @InteventionId
END
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressTermRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressTermRpt]
GO
Create   Procedure [dbo].[sp_ActivityTrackerProgressTermRpt]
(
@StudentId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN



DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select sce.ClassAcademicYearTermId FROM StudentClassEnrolment sce 
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where sce.StudentId = @StudentId 
		   AND ay.Name = @AcademicYear and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where StudentId = @StudentId 
										AND ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentActivityTrackerAreaCursor cursor FOR SELECT AreaId FROM StudentActivityTrackerGoal 
										where StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
										Group bY AreaId
	OPEN StudentActivityTrackerAreaCursor
	FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @Term, @AreaId, '',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId

		END
		CLOSE StudentActivityTrackerAreaCursor
	DEALLOCATE StudentActivityTrackerAreaCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, @Term, 0, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	SELECT * FROM @ActivityTrackerProgress
END
GO


IF object_ID(N'[dbo].[sp_GetSchoolClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolClasses]
GO
Create   Procedure [dbo].[sp_GetSchoolClasses]
(
@SchoolId int
)
as

Begin

select  COUNT(*) OVER() AS TotalRecords,s.Id,s.ClassName,
s.BoysCount,s.GirlsCount,s.StudentCount,s.TeacherCount,s.TeacherStudentRatio,
s.SchoolId, r.Name SchoolName from Class s
join School r on s.SchoolId = r.Id
where s.SchoolId = @SchoolId AND IsNull(s.IsDeleted, 0) = 0 

End
GO


IF object_ID(N'[dbo].[sp_InsertStudentComorbidConditions]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentComorbidConditions]
GO

Create   Procedure [dbo].[sp_InsertStudentComorbidConditions](
    @StudentId int,
	@StudentComorbidsType StudentComorbidsTypes ReadOnly ,
	@CreatedBy int
)As
Begin
 Delete From StudentComorbidConditions Where StudentId = @StudentId;
 Declare @Count int = 0;
 Select @Count = Count(ComorbidId) From @StudentComorbidsType;
 If (@Count > 0 )
 Begin
	 Insert Into StudentComorbidConditions
	 (
		ComorbidId,
		StudentId,		
		CreatedBy,
		CreatedDate
	 )
	 Select ComorbidId,@StudentId,@CreatedBy,GetDate() 
	 From @StudentComorbidsType
 End


  
End
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressTermEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressTermEducatorRpt]
GO
Create   Procedure [dbo].[sp_ActivityTrackerProgressTermEducatorRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Class NVARCHAR(512) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentActivityTrackerAreaCursor cursor FOR SELECT AreaId FROM StudentActivityTrackerGoal 
										where StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
										Group bY AreaId
	OPEN StudentActivityTrackerAreaCursor
	FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @Term, @AreaId, '',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId

		END
		CLOSE StudentActivityTrackerAreaCursor
	DEALLOCATE StudentActivityTrackerAreaCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, @Term, 0, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	--INSERT INTO @ActivityTrackerClassProgress (AcademicYear, Term, AreaId, AreaName,
	--					ToFocusCount, WIPCount, ProficientCount, TotalCount,
	--								ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
	--					VALUES(@AcademicYear, @Term, 0, 'Total',
	--							@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
	--							@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)

	Select * FROM @ActivityTrackerProgress
	--SELECT * FROM @ActivityTrackerClassProgress
END
GO


IF object_ID(N'[dbo].[sp_GetSchoolAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolAuditLog]
GO
Create   Procedure [dbo].[sp_GetSchoolAuditLog]
(
  @Id int NULL
)
AS
Begin
	Select  
	 sh.Id,
	 sh.ParentId,
	 sh.Name,
	 sh.SchoolTypeId,
	 sh.Phone,
	 sh.Address1,
	 sh.Address2,
	 sh.Locality,
	 c.Name As CityName,
	 t.Name As TalukName,
	 d.Name As DistrictName,
	 st.Name As StateName,
	 cr.Name As CountryName,
	 sh.Pincode,
	 sh.StudentCount,
	 sh.TeacherCount,
	 sh.TeacherStudentRatio,
	 sh.ClassCount,
	 sh.SchoolEmail,
	 sh.SchoolWebsite,
	 au.FirstName+' '+au.LastName As UpdatedBy,
	 sh.UpdatedDate,
	 sh.Activity
	From SchoolHistory sh	
	Left Join City_LookUp c on sh.CityId = c.Id
	Left Join Taluk_LookUp t on sh.TalukId = t.Id
	Left Join District_LookUp d on sh.DistrictId = d.Id
    Left Join State_LookUp st on sh.StateId = st.Id
	Left Join Country_LookUp cr on sh.CountryId =cr.Id
	Left Join AspNetUsers au on sh.UpdatedBy = au.Id
	Where IsNull(@Id,0) = 0 Or sh.SchoolId = @Id
	--Order By sh.SchoolId Asc,isnull(sh.ParentId,0) Asc
	Order By sh.Id DESC
End
GO


IF object_ID(N'[dbo].[sp_InsertStudentBaseLineGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentBaseLineGoal]
GO

Create   Procedure [dbo].[sp_InsertStudentBaseLineGoal]
    @StudentId INT,
    @StudentBaseLineId INT,
    @AreaId INT,
    @LongTermGoalId INT,
    @ShortTermGoalId INT,
    @GoalTaskId INT,
    @IsProficient BIT,
    @IsAddToTask BIT,
    @ProgressPrompt INT,
	@IsActive BIT,
    @CreatedBy INT,
    @CreatedDate DATETIME,
    @UpdatedBy INT,
    @UpdatedDate DATETIME
AS
BEGIN
    DECLARE @Id INT

    INSERT INTO [dbo].[StudentBaseLineGoal]
           ([StudentId], 
            [StudentBaseLineId], 
            [AreaId], 
            [LongTermGoalId], 
            [ShortTermGoalId], 
            [GoalTaskId], 
            [IsProficient], 
            [IsAddToTask], 
            [ProgressPrompt], 
            [CreatedBy], 
            [CreatedDate], 
            [UpdatedBy], 
            [UpdatedDate], 
            [IsDeleted])
    VALUES
           (@StudentId, 
            @StudentBaseLineId, 
            @AreaId, 
            @LongTermGoalId, 
            @ShortTermGoalId, 
            @GoalTaskId, 
            @IsProficient, 
            @IsAddToTask, 
            @ProgressPrompt, 
            @CreatedBy, 
            GETDATE(), 
            @UpdatedBy, 
            GETDATE(), 
            0);
    
    -- Optionally, return the Id of the inserted record
    SET @Id = SCOPE_IDENTITY()
	SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressEducatorClassRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressEducatorClassRpt]
GO

Create   Procedure [dbo].[sp_ActivityTrackerProgressEducatorClassRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
@Class NVARCHAR(25) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearClassIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @ClassId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearClassIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and (IsNull(@Class,'0') = '0' Or cayt.name = @Class) and ((ISNULL(@Term,'') = '' or t.Name = @Term))


--INSERT INTO @StudentActivityTrackerIdTbl (Id) 
--SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

 
	DECLARE StudentActivityTrackerClassCursor cursor FOR SELECT Id FROM @ClassAcademicYearClassIdTbl 										
		OPEN StudentActivityTrackerClassCursor
	
	FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear,
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId

		END
		CLOSE StudentActivityTrackerClassCursor
	DEALLOCATE StudentActivityTrackerClassCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerClassProgress (AcademicYear, Term,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	SELECT * FROM @ActivityTrackerClassProgress
END
GO


IF object_ID(N'[dbo].[sp_GetRoles]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetRoles]
GO
Create   Procedure [dbo].[sp_GetRoles]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
    SELECT 
	 COUNT(*) OVER() AS TotalRecords,
	Id,
	Name,
	RoleTypeId,
	IsSystemRole,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted
    FROM 
        Role
	Where IsNull(IsDeleted, 0) = 0   And 
	      IsNull(IsActive, 1) = @Status And
		  @Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%'

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'RoleTypeId' and @SortDirection = 'asc' THEN RoleTypeId END asc,
		CASE WHEN @SortBy = 'RoleTypeId' and @SortDirection = 'desc' THEN RoleTypeId END desc,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_InsertStudentBaseLine]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentBaseLine]
GO
Create   Procedure [dbo].[sp_InsertStudentBaseLine]
(
	@StudentId INT,
    @ClassAcademicYearTermId INT,
    @IsFreeze BIT,
    @CreatedBy INT,
    @CreatedDate DATETIME,
    @UpdatedBy INT,
    @UpdatedDate DATETIME,
    @IsDeleted BIT = NULL,
	@IsActive BIT = NULL
) 
AS 
BEGIN
	DECLARE @Id int
	INSERT INTO [dbo].[StudentBaseLine]
		([StudentId], 
		[ClassAcademicYearTermId], 
		[IsFreeze], 
		[CreatedBy], 
		[CreatedDate], 
		[UpdatedBy], 
		[UpdatedDate], 
		[IsDeleted], [IsActive])
	VALUES
		(@StudentId, 
		@ClassAcademicYearTermId, 
		@IsFreeze, 
		@CreatedBy, 
		GETDATE(), 
		@UpdatedBy, 
		GETDATE(), 
		0, 1);
    SET @Id = SCOPE_IDENTITY()
	SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressClassEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressClassEducatorRpt]
GO
Create   Procedure [dbo].[sp_ActivityTrackerProgressClassEducatorRpt]
(
@AcademicYear NVARCHAR(25),
@SchoolId int = 0,
@CurrentUserId int = 0
)
as
BEGIN
DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearClassIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)

DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), ClassName NVARCHAR(50), ClassId int, TeacherId int, TeacherName NVARCHAR(200),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), ClassName NVARCHAR(50), ClassId int, TeacherId int, TeacherName NVARCHAR(200),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

Declare @ClassId int
Declare @TeacherId int
Declare @ClassName nvarchar(50)
Declare @TeacherName nvarchar(100)
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)
Declare @TotalPercent decimal(5,2)


Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4

INSERT INTO @ClassAcademicYearClassIdTbl (Id) 
Select cayt.Id FROM ClassAcademicYearTerm cayt 
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id		
		 Where ay.Name = @AcademicYear and cayt.IsActive = 1 and cayt.IsDeleted = 0
				AND (IsNULL(@SchoolId, 0) = 0 OR cayt.SchoolId = @SchoolId)

DECLARE StudentActivityTrackerClassCursor cursor FOR SELECT Id FROM @ClassAcademicYearClassIdTbl 										
		OPEN StudentActivityTrackerClassCursor
	FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		WHILE @@FETCH_STATUS = 0		
		BEGIN

		        Select @ClassName = Concat(ISNULL(c.Name,''),' : ',t.Name) From ClassAcademicYearTerm c
				                    JOIN Term t on t.id = c.TermId and t.IsActive = 1
				                    Where c.Id = @ClassId and c.IsActive = 1 and c.IsDeleted = 0
				Select @TeacherId = ISNULL(e.Id,0), @TeacherName = ISNULL(e.Name,'Not Assigned') From Educator e  join EducatorClassEnrolment ec
									on ec.EducatorId = e.id 
									Where ec.ClassAcademicYearTermId = @ClassId and e.IsActive = 1 and e.IsDeleted = 0
				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
					SET @TotalPercent = ROUND(@ToFocusPercentage + @WIPPercentage + @ProficientPercentage, 0)
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
					SET @TotalPercent = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, ClassName, ClassId, TeacherId,TeacherName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @ClassName, @ClassId, @TeacherId,Isnull(@TeacherName,'NA'),
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalPercent,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				Set @TeacherName = null
			FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		END
		
		CLOSE StudentActivityTrackerClassCursor
	DEALLOCATE StudentActivityTrackerClassCursor 


	SELECT * FROM @ActivityTrackerProgress
END
GO


IF object_ID(N'[dbo].[sp_GetRoleResourceActionPermissions]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetRoleResourceActionPermissions]
GO
Create   Procedure [dbo].[sp_GetRoleResourceActionPermissions]
(
	@RoleId int
)
AS
BEGIN
SET NOCOUNT ON;
	
	Select ResourceActionId FROM ResourceActionPermission where RoleId = @RoleId AND IsActive = 1 and IsDeleted = 0
  
END
GO


IF object_ID(N'[dbo].[sp_InsertStudentActivityTrackerGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudentActivityTrackerGoal]
GO
Create   Procedure [dbo].[sp_InsertStudentActivityTrackerGoal]  
    @StudentId INT,  
    @StudentActivityTrackerId INT,  
    @AreaId INT,  
    @LongTermGoalId INT,  
    @ShortTermGoalId INT,  
    @GoalTaskId INT,  
    @IsProficient BIT,  
    @Status INT,
    @ProgressPrompt INT,
    @IsCarryForward BIT,
    @CreatedBy INT,
    @UpdatedBy INT,
    @IsDeleted BIT = 0
AS  
BEGIN  
    DECLARE @CurrentDate DATETIME = GETDATE()

    INSERT INTO [dbo].[StudentActivityTrackerGoal]  
           ([StudentId],   
            [StudentActivityTrackerId],   
            [AreaId],   
            [LongTermGoalId],   
            [ShortTermGoalId],   
            [GoalTaskId],   
            [IsProficient],   
            [Status],
            [ProgressPrompt],   
            [IsCarryForward],
            [CreatedBy],
            [CreatedDate],   
            [UpdatedBy],
            [UpdatedDate],   
            [IsDeleted])  
    VALUES
           (@StudentId,   
            @StudentActivityTrackerId,   
            @AreaId,   
            @LongTermGoalId,   
            @ShortTermGoalId,   
            @GoalTaskId,   
            @IsProficient,   
            @Status,
            @ProgressPrompt,   
            @IsCarryForward,
            @CreatedBy,
            @CurrentDate,   
            @UpdatedBy,
            @CurrentDate,   
            @IsDeleted)
      
    SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[ReseedTable]') IS NOT NULL 
           DROP PROCEDURE [dbo].[ReseedTable]
GO
Create   Procedure [dbo].[ReseedTable]
(
@TableName nvarchar(512)
)
as
Begin
--Declare @TableName AS NVARCHAR(512)
Declare @Sql AS NVARCHAR(max)
Declare @Max int

SET @Sql =  'select @max=max([Id]) from ['+@TableName+']'
exec sp_executesql @Sql, N'@max int out', @Max out

if @max IS NULL   --check when max is returned as null
  SET @max = 0

SET @Sql = 'DBCC CHECKIDENT ('+'''['+@TableName+']'', RESEED, '+CAST(@max AS NVARCHAR(MAX))+')'

PRINT @Sql
exec sp_executesql @Sql

End
GO


IF object_ID(N'[dbo].[sp_GetRoleById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetRoleById]
GO
Create   Procedure [dbo].[sp_GetRoleById]
(
@Id int
)
AS
BEGIN
    SELECT 
	r.Id,
	r.Name,
	r.RoleTypeId, 
	r.IsSystemRole,
	r.IsActive,
	r.CreatedBy,
	r.CreatedDate,
	r.UpdatedBy,
	r.UpdatedDate,
	r.IsDeleted
	
    FROM 
        Role r
		Where r.Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_InsertStudent]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertStudent]
GO

Create   Procedure [dbo].[sp_InsertStudent]
(
    @Id int,
	@FirstName varchar(256),
	@LastName varchar(256),
    @SchoolId int,
    @GenderId int,
	@DOB datetime,
	@GRNo int,
    @Address1 nvarchar(512),
    @Address2 nvarchar(512),
    @Locality int,
    @CityId int,
    @TalukId int,
    @DistrictId int,
    @StateId int,
    @CountryId int,
    @Pincode nvarchar(10),
    @IsActive bit,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime,
	@DisabilityTypeId int = null,
    @UDIDURL nvarchar(512) = null,
	@ClassId int = null,
	@Aadhar nvarchar(512) = null, 
	@AcademicYear nvarchar(512) = null,
	@NumberOfSiblings INT = NULL,
	@FamilyMedicalHistory nvarchar(MAX) = NULL,
	@AcademicYearId int = NULL,
	@TermId int = NULL,
	@ClassAcademicYearTermId int = NULL,
	@SeverityTypeId int = null
)
AS
BEGIN
    DECLARE @StudentId int
        -- Insert Student Data --
        INSERT INTO Student(
            FirstName,
			LastName,
		    SchoolId,
            GenderId,
			DOB,
			GRNo,
            Address1,
            Address2,
            Locality,
            CityId,
            TalukId,
            DistrictId,
            StateId,
            CountryId,
            Pincode,
            IsActive,
            CreatedBy,
            CreatedDate,
            UpdatedBy,
            UpdatedDate,
			IsDeleted,
			ClassId,
			AcademicYear,
			SeverityTypeId
        )
        VALUES
        (
		    @FirstName,
			@LastName,
            @SchoolId,
            @GenderId,
			@DOB,
			@GRNo,
            @Address1,
            @Address2,
            @Locality,
            @CityId,
            @TalukId,
            @DistrictId,
            @StateId,
            @CountryId,
            @Pincode,
            @IsActive,
            @CreatedBy,
            @CreatedDate,
            @CreatedBy,
            @CreatedDate,0, @ClassId, @AcademicYear,@SeverityTypeId
        )

        SET @StudentId = SCOPE_IDENTITY()


		INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId, IsCurrentActive,
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					Values(@StudentId, @ClassAcademicYearTermId, 1, @CreatedBy, GETDATE(),@UpdatedBy, GETDATE(),0)

        SELECT @StudentId
END
GO


IF object_ID(N'[dbo].[InsertUserRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[InsertUserRole]
GO
Create   Procedure [dbo].[InsertUserRole]
(
@Id int,
@UserId int,
@RoleId int,
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)

as 
BEGIN
INSERT INTO UserRoles(UserId,RoleId,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate)
VALUES (@UserId,@RoleId,1,@CreatedBy,GETDATE(),@UpdatedBy,GETDATE())

Set @Id = SCOPE_IDENTITY()
Select @Id

END
GO


IF object_ID(N'[dbo].[sp_GetQualifications]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetQualifications]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetQualifications]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from Qualification_LookUp Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertState]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertState]
GO


Create   Procedure [dbo].[sp_InsertState]
(
	@Id int,
    @Name nvarchar(512),
    @IsActive bit,
    @CountryId int,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN   
    INSERT INTO State_LookUp
    (
        Name,
        IsActive,
        CountryId,
        CreatedBy,
        CreatedDate,
        UpdatedBy,
        UpdatedDate,
        IsDeleted
    )
    VALUES
    (
        @Name,
        1,
        @CountryId,
        @CreatedBy,
        GETDATE(),
        @UpdatedBy,
        GETDATE(),
        0
    )
    
    SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[GetSchoolsByState]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetSchoolsByState]
GO
Create   Procedure [dbo].[GetSchoolsByState](
 @StateId int = 0
)AS
Begin
  Select 
	Id,
	[Name] 
  From School 
  Where (@StateId = 0 Or StateId = @StateId)
  And IsActive = 1 And IsNUll(IsDeleted,0) = 0 
  Order By [Name] Asc;
End
GO


IF object_ID(N'[dbo].[sp_GetQualificationById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetQualificationById]
GO
Create   Procedure [dbo].[sp_GetQualificationById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        Qualification_LookUp
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_InsertShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertShortTermGoal]
GO
Create   Procedure [dbo].[sp_InsertShortTermGoal]
(
    @Id int,
@LongTermGoalId int,
@Name nvarchar(512),
@Description nvarchar(max),
@MultiLanguageStr nvarchar(max),
@ExternalUrl nvarchar(512),
@FlashCardUrl nvarchar(512),
@AreaId int,
@DisplayOrder int,
    @IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)

as

Begin
Insert into ShortTermGoal(LongTermGoalId,Name,Description,MultiLanguageStr,ExternalUrl,FlashCardUrl,AreaId,
DisplayOrder,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
Values(@LongTermGoalId,@Name,@Description,@MultiLanguageStr,@ExternalUrl,@FlashCardUrl,@AreaId,
@DisplayOrder,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)

Select SCOPE_IDENTITY()
End
GO


IF object_ID(N'[dbo].[GetEmailTemplates]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetEmailTemplates]
GO
Create   Procedure [dbo].[GetEmailTemplates]

as

Begin
Select * from EmailTemplate Where IsActive = 1 and IsDeleted = 0
End
GO


IF object_ID(N'[dbo].[sp_GetPtmInitialData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPtmInitialData]
GO
/**
****Stored Procedure to get initial data
**/

Create   Procedure [dbo].[sp_GetPtmInitialData]
(
  @SchoolId int,
  @StudentId int
)
As
Begin
 
  /*Get teachers list by school id*/
		  Select 
			t.Id ,
			t.Name,
			' ' as Field
		  From Educator t
		  Where t.SchoolId = @SchoolId And t.IsDeleted = 0
		  Order By t.Name Asc;

   /*Get parents list by student id*/
		  Select 
			f.Id ,
			f.ParentFirstName+ ' ' + f.ParentLastName as "Name",
			' ' as Field
		  From Family f
		  Where f.StudentId = @StudentId And f.IsDeleted = 0
		  Order By (f.ParentFirstName+ ' ' + f.ParentLastName) Asc

End
GO


IF object_ID(N'[dbo].[sp_InsertSchoolUsers]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertSchoolUsers]
GO
Create   Procedure [dbo].[sp_InsertSchoolUsers]
(
@SchoolId int,
@SchoolUsers dbo.SchoolUsersTable READONLY,
@CreatedBy int,
@UpdatedBy int
)
as
BEGIN

Declare @count varchar(512);
  -- Insert School Users Data ---

   select @count = Count(*) from @SchoolUsers

  if( @count > 0)
  Begin
	 Insert into AspNetUsers(
			FirstName,
			LastName,
			Email,
			Phone,
			PasswordHash,
			SchoolId,
			LastLoginDate,
			IsActive,
			CreatedBy,
			CreatedDate,
			UpdatedBy,
			UpdatedDate,
			EmailConfirmed,
			TwoFactorEnabled,
			LockoutEnabled,
			AccessFailedCount,
			UserName,
			PasswordExpired,
			IsDeleted
		 )

		 Select 
		FirstName,
		LastName,
		Email,
		Phone,
		PasswordHash,
		@SchoolId,
		GetDate(),
		1,
		@CreatedBy,
		Getdate(),
		@UpdatedBy,
		Getdate(),
		0,
		1,
		0,
		0,
		Email,
		0,
		0
		 from @SchoolUsers
	
	 -- insert admin role for the above users

	 Select u.Id,u.FirstName,u.LastName,u.Email,u.Phone,u.SchoolId,
	 u.CreatedBy,u.CreatedDate,u.UpdatedBy,u.UpdatedDate,u.IsActive,u.IsDeleted into #temp1 
	 from AspNetUsers u
	 join @SchoolUsers s on u.Email = s.Email

	 Insert into UserRoles(UserId,RoleId,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
	 Select Id,(Select Id from Role where Name = 'School Admin'),
	        IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted from #temp1

  

	select  COUNT(*) OVER() AS TotalRecords,s.Id,s.FirstName,s.LastName,s.Email,s.Phone,s.SchoolId, 
	rr.Id RoleId,rr.Name RoleName from #temp1 s
	join UserRoles r on s.Id = r.UserId
	join Role rr on r.RoleId = rr.Id;
	
End
END
GO


IF object_ID(N'[dbo].[GetClassByName]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetClassByName]
GO
Create   Procedure [dbo].[GetClassByName]
(
@SchoolId int,
@ClassName nvarchar(512)
)

as

Begin
Select * from Class where SchoolId = @SchoolId and ClassName = @ClassName

End
GO


IF object_ID(N'[dbo].[sp_GetPtmDetailsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPtmDetailsById]
GO
Create   Procedure [dbo].[sp_GetPtmDetailsById]
(
	@Id int
)
As
Begin
   	
	Select 
		Id,
		MeetingDate,
		StudentId,
		AcademicYear,
		DiscussionSummary,
		BehaviouralObservation,
		Challenges,
		TeachersFeedback,
		ParentFeedback,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate
	From PTMDetails
	Where Id = @Id And IsDeleted = 0
	Union
	Select 
		0 as Id,		
		getdate() as MeetingDate,
		0 as StudentId,
		'' as AcademicYear,
		'' as DiscussionSummary,
		'' as BehaviouralObservation,
		'' as Challenges,
		'' as TeachersFeedback,
		'' as ParentFeedback,
		0 as CreatedBy,
		getdate() as CreatedDate,
		0 as UpdatedBy,
		getdate() as UpdatedDate
	Where not exists(Select Id  From PTMDetails Where Id = @Id And IsDeleted = 0);

	Select 
		DiscussionId as Id
	From PTMDiscussionPoints
	Where MeetingId = @Id;

	Select
		FamilyId as Id
	From PTMParentAttendees
	Where MeetingId = @Id;

	Select 
		TeacherId as Id
	From PTMSchoolAttendees
	Where MeetingId = @Id;
		
End
GO


IF object_ID(N'[dbo].[sp_InsertSchoolOther]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertSchoolOther]
GO
Create   Procedure [dbo].[sp_InsertSchoolOther]
(
@SchoolId int,
@BoysCount int,
@GirlsCount int,
@SchoolEmail nvarchar(512),
@SchoolWebsite nvarchar(512),
@GrantsType dbo.SchoolGrantsTable READONLY,
@AffiliationsType dbo.SchoolAffiliationsTable READONLY,
@CertificationsType dbo.SchoolCertificationsTable READONLY,
@FacilitiesType dbo.SchoolFacilitiesTable READONLY,
@SchoolDocumentsType dbo.SchoolDocumentsTable READONLY,
@UpdatedBy int
)
as
BEGIN
Declare @count varchar(512)
  -- Insert School Other Data ---
  Update School Set SchoolEmail = @SchoolEmail,
         SchoolWebsite = @SchoolWebsite,
		 BoysCount = @BoysCount,
		 GirlsCount = @GirlsCount
  Where Id = @SchoolId

  -- Insert into School Affiliations
  select @count = Count(*) from @AffiliationsType
  print 'Aff: ' + @count
  if( @count > 0)
  Begin
  print 'delete'
	  Delete from School_Affiliations where SchoolId = @SchoolId 
  print 'insert'
	  Insert Into School_Affiliations(
	  SchoolId,
	  AffiliationId,
	  Other,
	  IsActive,
	  CreatedDate,
	  CreatedBy,
	  UpdatedBy,
	  UpdatedDate)

     Select @SchoolId,AffiliationId,Other,1,GetDate(),@UpdatedBy,@UpdatedBy,GetDate() from @AffiliationsType
  End


    -- Insert into School Certifications
  select @count = Count(*) from @CertificationsType
    print 'Cer: ' + @count
  if( @count > 0)
  Begin
	  Delete from School_Certifications where SchoolId = @SchoolId 

	  Insert Into School_Certifications(SchoolId,CertificationId,Other,IsActive,CreatedDate,CreatedBy,UpdatedBy,UpdatedDate)
	  Select @SchoolId,CertificationId,Other,1,GetDate(),@UpdatedBy,@UpdatedBy,GetDate() from @CertificationsType 
  End


    -- Insert into School Facilities
  select @count = Count(*) from @FacilitiesType
    print 'Fac: ' + @count
  if( @count > 0)
  Begin
	  Delete from School_Facilities where SchoolId = @SchoolId 

	  Insert Into School_Facilities(SchoolId,FacilityId,Other,IsActive,CreatedDate,CreatedBy,UpdatedBy,UpdatedDate)
	  Select @SchoolId,FacilityId,Other,1,GetDate(),@UpdatedBy,@UpdatedBy,GetDate() from @FacilitiesType 
  End


    -- Insert into School Grants
  select @count = Count(*) from @GrantsType
    print 'Gra: ' + @count
  if( @count > 0)
  Begin
  print 'delete'
	  Delete from School_Grants where SchoolId = @SchoolId 
  print 'insert'
	  Insert Into School_Grants(SchoolId,GrantId,Other,IsActive,CreatedDate,CreatedBy,UpdatedBy,UpdatedDate)
	  Select @SchoolId,GrantId,Other,1,GetDate(),@UpdatedBy,@UpdatedBy,GetDate() from @GrantsType
  End


   -- Insert into School Document
  select @count = Count(*) from @SchoolDocumentsType
    print 'Docs: ' + @count
  if( @count > 0)
  Begin
	  Delete from School_Documents where SchoolId = @SchoolId 

	  Insert Into School_Documents(SchoolId, [Url], DocumentType,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate)
	  Select @SchoolId,[Url],DocumentType, @UpdatedBy,GetDate(),@UpdatedBy,GetDate()
	  from @SchoolDocumentsType 
  End


  Select s.Id SchoolId,SchoolEmail,SchoolWebsite,BoysCount,GirlsCount,s.UpdatedBy
  From School s Where s.Id = @SchoolId
 
END
GO


IF object_ID(N'[dbo].[GetClassAcademicYearTermData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetClassAcademicYearTermData]
GO
Create   Procedure [dbo].[GetClassAcademicYearTermData]
    @TermId INT,
    @AcademicYearId INT
AS
BEGIN
    SELECT 
        cat.*, 
        ay.Name AS academic_year_name  -- Assuming the name of the academic year is stored in the 'Name' column
    FROM 
        ClassAcademicYearTerm cat
    JOIN 
        AcademicYear ay ON cat.AcademicYearId = ay.Id  -- Correct column names in the JOIN
    WHERE 
        cat.TermId = @TermId AND ay.Id = @AcademicYearId;  -- Use TermId from ClassAcademicYearTerm
END;
GO


IF object_ID(N'[dbo].[sp_GetPtmDataById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPtmDataById]
GO
Create   Procedure [dbo].[sp_GetPtmDataById]
(
	@Id int
)
As
Begin
   	
	Select 
		Id,
		MeetingDate,
		StudentId,
		AcademicYear,
		DiscussionSummary,
		BehaviouralObservation,
		Challenges,
		TeachersFeedback,
		ParentFeedback,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate
	From PTMDetails
	Where Id = @Id And IsDeleted = 0
	Union
	Select 
		0 as Id,		
		getdate() as MeetingDate,
		0 as StudentId,
		'' as AcademicYear,
		'' as DiscussionSummary,
		'' as BehaviouralObservation,
		'' as Challenges,
		'' as TeachersFeedback,
		'' as ParentFeedback,
		0 as CreatedBy,
		getdate() as CreatedDate,
		0 as UpdatedBy,
		getdate() as UpdatedDate
	Where not exists(Select Id  From PTMDetails Where Id = @Id And IsDeleted = 0);
End
GO


IF object_ID(N'[dbo].[sp_InsertSchoolClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertSchoolClasses]
GO
Create   Procedure [dbo].[sp_InsertSchoolClasses]
(
@SchoolId int,
@SchoolClasses dbo.SchoolClassesTable READONLY,
@CreatedBy int,
@UpdatedBy int
)
as
BEGIN

Declare @count varchar(512)
  -- Insert School Classes Data ---

   select @count = Count(*) from @SchoolClasses

  if( @count > 0)
  Begin
	 Insert into Class(
	    ClassName,
		BoysCount,
		GirlsCount,
		StudentCount,
		TeacherCount,
		TeacherStudentRatio,
		SchoolId,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate
	 )

     Select 
	    ClassName,
		BoysCount,
		GirlsCount,
		StudentCount,
		TeacherCount,
		TeacherStudentRatio,
		@SchoolId,
		1,
		@CreatedBy,
		Getdate(),
		@UpdatedBy,
		Getdate()
	 from @SchoolClasses

select  COUNT(*) OVER() AS TotalRecords,s.Id,s.ClassName,
s.BoysCount,s.GirlsCount,s.StudentCount,s.TeacherCount, s.TeacherStudentRatio,
s.SchoolId, r.Name SchoolName from Class s
join School r on s.SchoolId = r.Id
where s.SchoolId = @SchoolId And isnull(s.IsDeleted,0) =0
End
END
GO


IF object_ID(N'[dbo].[DeleteSchoolDocsBySchoolId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[DeleteSchoolDocsBySchoolId]
GO

Create   Procedure [dbo].[DeleteSchoolDocsBySchoolId]
(
    @SchoolId int
)
AS
BEGIN
	  DELETE FROM School_Documents where SchoolId = @SchoolId
END
GO


IF object_ID(N'[dbo].[sp_GetPromptTypesList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPromptTypesList]
GO
Create   Procedure [dbo].[sp_GetPromptTypesList]  
 -- Add the parameters for the stored procedure here  
	@Filter varchar(512) = null,  
	@PageNumber int = 1,  
	@PageSize int = 25,  
	@SortBy varchar(20) = 'Id',   
	@SortDirection varchar(10) = 'desc'  ,
	@Status bit = 1
AS  
BEGIN  
 -- SET NOCOUNT ON added to prevent extra result sets from  
 -- interfering with SELECT statements.  
 SET NOCOUNT ON;  
  IF @PageNumber IS NULL  
    BEGIN  
        SET @PageNumber = 1  
    END  
      
    IF @PageSize IS NULL  
    BEGIN  
        SET @PageSize = 25  
    END  
    -- Insert statements for procedure here  
 Select   
  COUNT(*) OVER() AS TotalRecords,  
  pt.Id,  
  pt.Name,  
  pt.displayOrder,  
  pt.isActive,  
  pt.ShortName,   
  pt.CreatedBy,  
  pt.CreatedDate,  
  pt.UpdatedBy,  
  pt.UpdatedDate  
 From PromptTypes pt  
 Where IsNull(pt.IsDeleted, 0) = 0 And  IsActive = ISNULL(@Status, 1) and
  @Filter is null or   
  (Lower(pt.Name) Like '%'+lower(trim(@Filter))+'%' Or  
  Lower(pt.ShortName) Like '%'+lower(trim(@Filter))+'%')  
  Order By   
  CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN pt.Id END asc,  
  CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN pt.Id END desc,  
  CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN pt.Name END,    
  CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN pt.Name END desc,    
  CASE WHEN @SortBy = 'ShortName' and @SortDirection = 'asc' THEN pt.shortName END asc,  
  CASE WHEN @SortBy = 'ShortName' and @SortDirection = 'desc' THEN pt.shortName END desc  
  OFFSET (@PageNumber-1)*@PageSize ROWS  
  FETCH NEXT @PageSize ROWS ONLY   
END
GO


IF object_ID(N'[dbo].[sp_InsertSchoolAdmin]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertSchoolAdmin]
GO
Create   Procedure [dbo].[sp_InsertSchoolAdmin]
(
@Id int,
@FirstName nvarchar(256),
@LastName nvarchar(256),
@Email nvarchar(512),
@SchoolId int,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UdatedDate datetime
)

as

Begin
Declare @UserId int, @RoleId int
If(@Id = 0)
Begin
	Insert into AspNetUsers(FirstName,LastName,SchoolId,Email,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsActive)
	Values(@FirstName,@LastName,@SchoolId,@Email,@CreatedBy,GETDATE(),@UpdatedBy,GETDATE(),1)
	Set @UserId = SCOPE_IDENTITY()
	Select @RoleId = Id from Role Where Name = 'Admin'
    -- Insert admin role for user role
	Insert into UserRoles(UserId,RoleId,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate)
	Values(@UserId,@RoleId,1,@CreatedBy,GETDATE(),@UpdatedBy,GETDATE())
End
Else
Begin
	Update [User] Set FirstName = @FirstName,
	LastName = @LastName,
	SchoolId = @SchoolId,
	Email = @Email,
	UpdatedBy = @UpdatedBy,
	UpdatedDate = GETDATE(),
	IsActive = 1 
	Where Id = @Id
End
End
GO


IF object_ID(N'[dbo].[Delete_Family_Student_Mapping]') IS NOT NULL 
           DROP PROCEDURE [dbo].[Delete_Family_Student_Mapping]
GO
Create   Procedure [dbo].[Delete_Family_Student_Mapping]
(
@Id int
)
as
Begin
    update Family_Student_Mapping set
    IsDeleted = 1,
    UpdatedDate = GETDATE()
    where Id = @Id;
    select @Id;
 End
GO


IF object_ID(N'[dbo].[sp_GetPromptTypeById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPromptTypeById]
GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create   Procedure [dbo].[sp_GetPromptTypeById] 
	@Id int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT * from PromptTypes where id = @Id
END
GO


IF object_ID(N'[dbo].[sp_InsertSchool]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertSchool]
GO
--exec sp_InsertSchool 0,'Test School',2,'1234567890','Address-1',Null,'Nizampet',1,1,1,1,2,'500090',12,'3:4',3,3,'test@test.com','test.com',1,1,'2024-03-15',1,'2024-03-15'

Create   Procedure [dbo].[sp_InsertSchool]
(
@Id int,
@Name nvarchar(512),
@SchoolTypeId int,
@Phone nvarchar(20),
@Address1 nvarchar(512),
@Address2 nvarchar(512),
@Locality int,
@CityId int,
@TalukId int,
@DistrictId int,
@StateId int,
@CountryId int,
@Pincode nvarchar(10),
@StudentCount int,
@TeacherStudentRatio nvarchar(15),
@TeacherCount int,
@ClassCount int,
@SchoolEmail nvarchar(512),
@SchoolWebsite nvarchar(512),
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)
as
BEGIN
Declare @SchoolId int
  -- Insert School Data ---
	 Insert into School(
	    Name,
		SchoolTypeId,
		Phone,
		Address1,
		Address2,
		Locality,
		CityId,
		TalukId,
		DistrictId,
		StateId,
		CountryId,
		Pincode,
		StudentCount,
		TeacherStudentRatio,
		TeacherCount,
		ClassCount,
		SchoolEmail,
		SchoolWebsite,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		IsDeleted
	 )
	 values
	 (
	    @Name,
		@SchoolTypeId,
		@Phone,
		@Address1,
		@Address2,
		@Locality,
		@CityId,
		@TalukId,
		@DistrictId,
		@StateId,
		@CountryId,
		@Pincode,
		@StudentCount,
		@TeacherStudentRatio,
		@TeacherCount,
		@ClassCount,
		@SchoolEmail,
		@SchoolWebsite,
		@IsActive,
		@CreatedBy,
		GETDATE(),
		@CreatedBy,
		GETDATE(),0
	 )

	 Set @SchoolId = SCOPE_IDENTITY()
	 Select @SchoolId
END
GO


IF object_ID(N'[dbo].[ClearTable]') IS NOT NULL 
           DROP PROCEDURE [dbo].[ClearTable]
GO
CREATE   Procedure [dbo].[ClearTable]
(
@TableName nvarchar(512)
)
as
Begin
--Declare @TableName AS NVARCHAR(512)
Declare @Sql AS NVARCHAR(max)
Declare @Max int

SET @Sql =  'IF (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = ''dbo'' 
                 AND  TABLE_NAME = '''+@TableName+'History'')) BEGIN DELETE FROM '+@TableName+'History END'
--PRINT @Sql
exec sp_executesql @Sql

SET @Sql =  'IF (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = ''dbo'' 
                 AND  TABLE_NAME = '''+@TableName+'History'')) BEGIN EXEC [ReseedTable] '+@TableName+'History END'
--PRINT @Sql
exec sp_executesql @Sql

SET @Sql =  'DELETE FROM '+@TableName
exec sp_executesql @Sql

SET @Sql =  '[ReseedTable] '+@TableName
exec sp_executesql @Sql


End
GO


IF object_ID(N'[dbo].[sp_GetPreviousAcademicYear]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetPreviousAcademicYear]
GO

Create   Procedure [dbo].[sp_GetPreviousAcademicYear]
(
    @StudentId INT
)
AS
BEGIN
    SELECT TOP 1 ay.Name AS PreviousAcademicYear
    FROM AcademicYear ay
    JOIN ClassAcademicYearTerm cayt ON ay.Id = cayt.AcademicYearId
    JOIN StudentClassEnrolment sce ON sce.ClassAcademicYearTermId = cayt.Id
    WHERE sce.StudentId = @StudentId
      AND CAST(LEFT(ay.Name, 4) AS INT) < 
          (SELECT TOP 1 CAST(LEFT(ay2.Name, 4) AS INT)
           FROM AcademicYear ay2
           JOIN ClassAcademicYearTerm cayt2 ON ay2.Id = cayt2.AcademicYearId
           JOIN StudentClassEnrolment sce2 ON sce2.ClassAcademicYearTermId = cayt2.Id
           WHERE sce2.StudentId = @StudentId AND sce2.IsCurrentActive = 1)
    ORDER BY CAST(LEFT(ay.Name, 4) AS INT) DESC;
END
GO


IF object_ID(N'[dbo].[sp_InsertRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertRole]
GO
Create   Procedure [dbo].[sp_InsertRole]
(
	@Id int,
	@Name nvarchar(512),
	@RoleTypeId int,
	@IsSystemRole bit = NULL,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	

Select @Id=ISNULL(MAX(Id),0) FROM Role

SET @Id = @Id + 1;

	 Insert into Role
	 (
		  Id
		  ,Name
		  ,RoleTypeId
		  ,IsSystemRole
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Id,
			@Name,
			@RoleTypeId,
			ISNULL(@IsSystemRole, 0),
			@IsActive,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_GetOccupations]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetOccupations]
GO

--exec sp_GetOccupations
Create   Procedure [dbo].[sp_GetOccupations]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from OccupationMaster Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertQualification]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertQualification]
GO
Create   Procedure [dbo].[sp_InsertQualification]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into Qualification_LookUp
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetOccupationById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetOccupationById]
GO
Create   Procedure [dbo].[sp_GetOccupationById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        OccupationMaster
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_InsertPtmDetails]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertPtmDetails]
GO
Create   Procedure [dbo].[sp_InsertPtmDetails](
    @Id int,
	@StudentId int,
	@MeetingDate date,
	@AcademicYear nvarchar(20),
	@ClassAcademicYearTermId int,
	@DiscussionSummary nvarchar(max),
	@BehaviouralObservation nvarchar(max),
	@Challenges nvarchar(max),
	@TeachersFeedback nvarchar(max),
	@ParentFeedback nvarchar(max),
	@DiscussionPoints  PTMListValueTable READONLY,
	@TeachersAttended PTMListValueTable READONLY,
	@ParentsAttended PTMListValueTable READONLY,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
As
Begin
  Declare @MeetingIdentity as int = 0;
  Insert into  PTMDetails 
	(
		StudentId,
		MeetingDate,
		AcademicYear,
		ClassAcademicYearTermId,
		DiscussionSummary,
		BehaviouralObservation,
		Challenges,
		TeachersFeedback,
		ParentFeedback,
		IsDeleted,
		CreatedBy,
		CreatedDate	
	)
	Values
	(
		@StudentId,
		@MeetingDate,
		@AcademicYear,
		@ClassAcademicYearTermId,
		@DiscussionSummary,
		@BehaviouralObservation,
		@Challenges,
		@TeachersFeedback,
		@ParentFeedback,
		0,
		@CreatedBy,
		@CreatedDate
	);

  Select @MeetingIdentity = SCOPE_IDENTITY();  

  Insert Into PTMSchoolAttendees(MeetingId,TeacherId)
	 Select 
	 @MeetingIdentity,
	 Id
	 From @TeachersAttended;

  
  Insert Into PTMParentAttendees(MeetingId,FamilyId)
	 Select 
	 @MeetingIdentity,
	 Id
	 From @ParentsAttended;

 
  Insert Into PTMDiscussionPoints(MeetingId,DiscussionId)
	 Select 
	 @MeetingIdentity,
	 Id
	 From @DiscussionPoints;

  Select @MeetingIdentity;
End
GO


IF object_ID(N'[dbo].[sp_GetNiepidClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetNiepidClasses]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetNiepidClasses]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from NiepidClass Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertPromptTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertPromptTypes]
GO
Create   Procedure [dbo].[sp_InsertPromptTypes] 
(
	@Name nvarchar(200),
	@ShortName nvarchar(100),
	@DisplayOrder int,
	@IsActive bit = 1,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)

AS
BEGIN
Declare @PromptTypeId int
	Insert into PromptTypes
	 (
		  Name
		  ,ShortName
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
		    @Name,
			@ShortName,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			null,
			null,
			0
	 )
	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetNiepidClassById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetNiepidClassById]
GO
Create   Procedure [dbo].[sp_GetNiepidClassById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        NiepidClass
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_InsertOrUpdateStudentIntervention]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertOrUpdateStudentIntervention]
GO

Create   Procedure [dbo].[sp_InsertOrUpdateStudentIntervention]
(    
	@StudentInterventionTable dbo.StudentInterventionTable readonly,
	@CreatedBy int
)As
Begin
	
	Merge StudentIntervention As Target
	Using @StudentInterventionTable  As Source
	On  Target.Id = Source.Id
	When Not Matched By Target Then
	Insert(StudentId,AcademicYear,TermId,InterventionDate,OutCome,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
	Values(StudentId,AcademicYear,TermId,InterventionDate,OutCome,@CreatedBy,GetDate(),@CreatedBy,GetDate(),0)
	When Matched And 1=1 Then
	Update Set 
		Target.StudentId = Source.StudentId,
		Target.AcademicYear = Source.AcademicYear,
		Target.TermId = Source.TermId,
		Target.InterventionDate = Source.InterventionDate,
		Target.OutCome = Source.OutCome,
		Target.UpdatedDate = GetDate(),
		Target.UpdatedBy = @CreatedBy;
End
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalWithAreasById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalWithAreasById]
GO
Create   Procedure [dbo].[sp_GetLongTermGoalWithAreasById]
(
@Id int
)
AS
BEGIN
    SELECT 
	l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted,
	a.Name as AreaName

    FROM 
        LongTermGoal l
		Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Join Area a on la.AreaId = a.Id
		Where l.Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_InsertOrUpdateStudentActivityTracker]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertOrUpdateStudentActivityTracker]
GO
Create   Procedure [dbo].[sp_InsertOrUpdateStudentActivityTracker]
(
  @Id int,
  @StudentId int, 
  @AcademicYear nvarchar(25),
  @TermId int,
  @MajorImprovements nvarchar(max),
  @AreasToBeImprovedOnNextYear nvarchar(max),
  @BehaviouralObservations nvarchar(max), 
  @ActivityFeedbacks dbo.StudentActivityFeedbackTable READONLY,
  @ActivityTasks dbo.StudentActivityTaskTable READONLY, 
  @ShortTermGoals StudentActivityShortTermGoalTable READONLY,
  @CreatedBy int,
  @CreatedDate datetime,
  @UpdatedBy int,
  @UpdatedDate datetime,
  @IsActive bit
)
AS
Begin
  Declare @TrackerId int = 0;
  If(@Id is null or @Id = 0)
   Begin
    Select @TrackerId =isnull(t.Id,0) From
	 (Select  Id, ROW_NUMBER() Over(Order By Id Desc) rowId From StudentActivityTracker Where StudentId = @StudentId
	 And Isnull(IsDeleted,0) = 0 And AcademicYear = @AcademicYear And TermId = IsNull(@TermId,1)) t where  rowId = 1
	 Set @TrackerId = ISNULL(@TrackerId,0);
   End
  Else
   Begin
	Set @TrackerId = @Id
   End
  If (@TrackerId =0)
	 Begin
		Insert Into StudentActivityTracker
		(
		    StudentId,
			AcademicYear,
			TermId,
			MajorImprovements,
			AreasToBeImprovedOnNextYear,
			BehaviouralObservations,			
			IsDeleted,
			CreatedBy,
			CreatedDate
		)
		Values
		(
	    	@StudentId,
			@AcademicYear,
			@TermId,
			@MajorImprovements,
			@AreasToBeImprovedOnNextYear,
			@BehaviouralObservations,	
			0,
			@CreatedBy,
			@CreatedDate
		);
	    Set @TrackerId = SCOPE_IDENTITY();
	 End
  Else If (@TrackerId > 0) 
	 Begin
		   Update StudentActivityTracker Set
			AcademicYear = @AcademicYear,
			TermId = @TermId,
			MajorImprovements = @MajorImprovements,
			AreasToBeImprovedOnNextYear = @AreasToBeImprovedOnNextYear,
			BehaviouralObservations = @BehaviouralObservations,			
			UpdatedBy =@UpdatedBy,
			UpdatedDate = @UpdatedDate
		  Where Id = @TrackerId;		  
	  End;
  Delete From StudentActivityTRacker_Feedback Where TrackerId = @TrackerId;
  Insert Into StudentActivityTRacker_Feedback
  (
	TrackerId,
	AreaId,
	Feedback
  )
  Select 
	@TrackerId,
	F.AreaId,
	F.Feedback
  From @ActivityFeedbacks F;

 Delete From StudentActivityTracker_ShortTermGoals Where TrackerId = @TrackerId;
 Insert Into StudentActivityTracker_ShortTermGoals
  (
	TrackerId,
	ShortTermGoalId,
	HowTheGoalAchieved,
	RecordProgress
  )
  Select 
	@TrackerId,
	S.ShortTermGoalId,
	S.HowTheGoalAchieved,
	S.RecordProgress
  From @ShortTermGoals S;

 Update sg Set
	IsCompleted = T.IsCompleted,
	CompletedDate = Case When T.IsCompleted = 1 Then Cast(T.CompletedDate  as datetime) Else Null End,	
	UpdatedBy = @UpdatedBy,
	UpdatedDate = getdate()
 From Student_Goal sg
	 Join @ActivityTasks T On sg.Id = T.Id
	 Where sg.StudentId = @StudentId

	select @TrackerId;
End
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalWithAreas]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalWithAreas]
GO
Create   Procedure [dbo].[sp_GetLongTermGoalWithAreas]

AS
BEGIN
    SELECT 
	l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted,
	a.Name as AreaName

    FROM 
        LongTermGoal l
		Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Join Area a on la.AreaId = a.Id
END
GO


IF object_ID(N'[dbo].[sp_InsertOrUpdateSetting]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertOrUpdateSetting]
GO
Create   Procedure [dbo].[sp_InsertOrUpdateSetting](
  @Id int,
  @Key nvarchar(25),
  @Description nvarchar(256),
  @Value nvarchar(25), 
  @IsActive bit,
  @IsDeleted bit,
  @CreatedBy int,
  @CreatedDate datetime,
  @UpdatedBy int NULL,
  @UpdatedDate datetime NULL
)
AS
Begin
 
 If(@Id = 0)
  Begin

	Declare @DisplayOrder int =0;
	Select @DisplayOrder = IsNull(Max(DisplayOrder),0)+1 From Settings
	Where Lower([Key]) = Lower(@Key);

	Insert Into Settings
	([Key],[Description],[Value],DisplayOrder,IsDeleted,CreatedBy,CreatedDate)
	Values
	(@Key,@Description,@Value,@DisplayOrder,@IsDeleted,@CreatedBy,@CreatedDate)

	Select SCOPE_IDENTITY()

  End
 Else If( @Id > 0)
  Begin

	Update Settings Set

		[Key] = isnull(@Key,[key]),
		[Description] = isnull(@Description,[Description]),
		[Value] = isnull(@Value,[Value]),
		IsDeleted = @IsDeleted,
		UpdatedBy = @UpdatedBy,
		UpdatedDate = @UpdatedDate

	Where Id = @Id

	Select @Id

  End


End
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalList]
GO
-- exec [sp_GetLongTermGoalList]
Create   Procedure [dbo].[sp_GetLongTermGoalList]
AS
BEGIN
	SELECT 
		l.Id,
		l.Name,
		la.AreaId as AreaIds,
		l.DisplayOrder,
		l.IsActive,
		l.IsDeleted

	FROM LongTermGoal l
	left join LongTermGoal_Area_Mapping la on la.LongTermGoalId = l.Id
	--join BA_Area a on a.Id = la.AreaId
	WHERE l.IsActive = 1 AND l.IsDeleted = 0 
	Order by l.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_InsertOrUpdateClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertOrUpdateClass]
GO
Create   Procedure [dbo].[sp_InsertOrUpdateClass]
(
@Id int,
@SchooldId int,
@ClassName varchar(512),
@StudentCount int,
@BoysCount int,
@GirlsCount int,
@TeacherCount int,
@TeacherStudentRatio varchar(15),
@IsActive bit,
@CreatedBy int,
@UpdatedBy int,
@CreatedDate datetime,
@UpdatedDate datetime
)
as
Begin

    -- Insert if id is greater than or equal to 0 and is null
    IF @Id <= 0 and @Id  is null
    BEGIN
                INSERT INTO Class(SchoolId, ClassName, StudentCount, BoysCount, GirlsCount, TeacherCount, TeacherStudentRatio, IsActive, CreatedBy,
                CreatedDate,UpdatedBy,UpdatedDate)
                VALUES(@SchooldId, @ClassName, @StudentCount, @BoysCount, @GirlsCount, @TeacherCount, @TeacherStudentRatio, 1, @CreatedBy,
                GETDATE(),@CreatedBy,GETDATE())
                select SCOPE_IDENTITY() as Id;
      END
    ELSE
    BEGIN
                update class set
                SchoolId = @SchooldId,
                ClassName = @ClassName, 
                StudentCount = @StudentCount, 
                BoysCount = @BoysCount, 
                GirlsCount = @GirlsCount, 
                TeacherCount = @TeacherCount, 
                TeacherStudentRatio = @TeacherStudentRatio, 
                UpdatedBy = @UpdatedBy,
                UpdatedDate = GETDATE()
                where Id = @Id;
                select @Id;
     END

End
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalById]
GO
Create   Procedure [dbo].[sp_GetLongTermGoalById]
(
    @Id int
)
AS
BEGIN
    SELECT 
	l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted,
	string_agg(la.AreaId,',') as AreaIds
    FROM 
        LongTermGoal l
		left Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
    WHERE 
        l.Id = @Id
	GROUP BY l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted;
END
GO


IF object_ID(N'[dbo].[sp_InsertOccupation]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertOccupation]
GO
Create   Procedure [dbo].[sp_InsertOccupation]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into OccupationMaster
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoal]
GO
Create   Procedure [dbo].[sp_GetLongTermGoal]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
    SELECT 
	Id,
	Name,
	Description,
	MultiLanguageStr,
	DisplayOrder,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted
    FROM 
        LongTermGoal
	Where IsNull(IsDeleted, 0) = 0   And 
	      IsNull(IsActive, 1) = @Status And
		  @Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%'

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_InsertNiepidClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertNiepidClass]
GO
Create   Procedure [dbo].[sp_InsertNiepidClass]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into NiepidClass
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetLanguages]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLanguages]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetLanguages]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,Code
		  ,LScript
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from LanguageMaster Where IsNull(IsDeleted, 0) = 0   And IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertLongTermGoal_Map]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertLongTermGoal_Map]
GO
Create   Procedure [dbo].[sp_InsertLongTermGoal_Map]
(
	@Id int,
	@Name nvarchar(512),
	--@Description nvarchar(max),
	--@MultiLanguageStr nvarchar(max)  = NULL,
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,	
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime,
	@AreaIds nvarchar(512)
)
as
BEGIN
Declare @LongTermId int
	 Insert into LongTermGoal
	 (
		Name,	
		DisplayOrder,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		IsDeleted		
	 )
	 values
	 (
			@Name,			
			@DisplayOrder,
			@IsActive,
			@CreatedBy,			
			getdate(),
			@CreatedBy,
			getdate(),
			0
	 )

	 SELECT @LongTermId = SCOPE_IDENTITY()
	 SELECT value into #temp1 FROM STRING_SPLIT(@AreaIds, ',');

	 Insert Into LongtermGoal_Area_Mapping(LongTermGoalId,AreaId,DisplayOrder,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
	 Select 
	 @LongTermId,
	 value,
	 @DisplayOrder,
	 @CreatedBy,
	 GETDATE(),
	 @CreatedBy,
	 GETDATE(),
	 0
	 From #temp1
	 SELECT @LongTermId;
END
GO


IF object_ID(N'[dbo].[sp_GetIncomeTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetIncomeTypes]
GO
Create   Procedure [dbo].[sp_GetIncomeTypes]

As

Begin
Select Id, Name from IncomeType_LookUp Where IsActive = 1 and IsDeleted = 0
End
GO


IF object_ID(N'[dbo].[sp_InsertLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertLongTermGoal]
GO
Create   Procedure [dbo].[sp_InsertLongTermGoal]
(
	@Id int,
	@Name nvarchar(512),
	@Description nvarchar(max),
	@MultiLanguageStr nvarchar(max)  = NULL,
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Insert into LongTermGoal
	 (
		  Name,
		Description,
		MultiLanguageStr,
		DisplayOrder,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		IsDeleted
	 )
	 values
	 (
			@Name,
			@Description,
			@MultiLanguageStr,
			@DisplayOrder,
			@IsActive,
			@CreatedBy,
			@CreatedDate,
			@UpdatedBy,
			@UpdatedDate,
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetIEPUsers]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetIEPUsers]
GO
Create   Procedure [dbo].[sp_GetIEPUsers]
(
@Filter varchar(512) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@Status bit = true,
@RoleName nvarchar(512) = null
)
as

Begin

SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' +Trim(@Filter) + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

select COUNT(*) OVER() AS TotalRecords,
    u.Id,u.FirstName,u.LastName,u.SchoolId, r.Name RoleName,r.Id RoleId,
	u.Email,u.EmailConfirmed,u.Phone, u.LastLoginDate,u.CreatedDate, 
	u.IsActive from AspNetUsers u
	join UserRoles ur on u.Id = ur.UserId
	join Role r on r.Id = ur.RoleId
	Where u.SchoolId IS NULL   
	AND IsNULL(u.IsActive, 1) = @Status and IsNULL(u.IsDeleted,0) = 0 
	and ((@condition = '%%' OR u.FirstName Like  @condition OR u.LastName Like @condition
	      OR r.Name Like @condition OR u.CreatedDate Like @condition)
		  AND (@RoleName is null OR r.Name = @RoleName))
	ORDER BY 
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN u.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN u.Id END desc,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'asc' THEN u.FirstName END,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'desc' THEN u.FirstName END desc,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'asc' THEN u.LastName END,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'desc' THEN u.LastName END desc,
	CASE WHEN @SortBy = 'Email' and @SortDirection = 'asc' THEN u.Email END,
	CASE WHEN @SortBy = 'Email' and @SortDirection = 'desc' THEN u.Email END desc,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'asc' THEN u.Phone END,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'desc' THEN u.Phone END desc,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'asc' THEN r.Name END,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'desc' THEN r.Name END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN u.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN u.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN u.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN u.CreatedDate END desc

	OFFSET (@PageNumber-1)*@PageSize ROWS
	FETCH NEXT @PageSize ROWS ONLY

End
GO


IF object_ID(N'[dbo].[sp_InsertGrantsLookUp]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertGrantsLookUp]
GO
--exec sp_InsertGrantsLookUp 'Test-2 Grants',1
Create   Procedure [dbo].[sp_InsertGrantsLookUp]
(
@LookupName varchar(512) = null,
@CreatedBy int = 1
)

as

Begin
Insert into Grants_LookUp values(@LookupName,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)

Select SCOPE_IDENTITY() as Id
End
GO


IF object_ID(N'[dbo].[sp_GetGrants]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGrants]
GO
Create   Procedure [dbo].[sp_GetGrants]
(
@Id int 
)
as

Begin
Select * from School_Grants where SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_InsertGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertGoalTasks]
GO
Create   Procedure [dbo].[sp_InsertGoalTasks]  
(  
@Id int,  
@ShortTermGoalId int,  
@Name nvarchar(512),  
@Description nvarchar(max),  
@MultiLanguageStr nvarchar(max),  
@DisplayOrder int,  
@IsActive bit,  
@CreatedBy int,  
@CreatedDate datetime,  
@UpdatedBy int,  
@UpdatedDate datetime  
)  
AS  
BEGIN  
Declare @LongTermId int, @AreaId int
Select Top 1 @LongTermId = LongTermGoalId from  ShortTermGoal Where Id = @ShortTermGoalId
Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping Where LongTermGoalId = @LongTermId

    Insert Into GoalTask (   
 Name,  
 Description,  
 MultiLanguageStr,  
 DisplayOrder,  
 IsActive,  
 CreatedBy,  
 CreatedDate,  
 UpdatedBy,  
 UpdatedDate,  
 IsDeleted,  
 LongTermGoalId,  
 ShortTermGoalId,
 AreaId
 )  
 values  
 (  
 @Name,  
 @Description,  
 @MultiLanguageStr,  
 @DisplayOrder,  
 1,  
 @CreatedBy,  
 Getdate(),  
 @CreatedBy,  
 GetDate(),  
 0,  
 @LongTermId,
 @ShortTermGoalId,
@AreaId
 )  
 Select SCOPE_IDENTITY()  
  
END
GO


IF object_ID(N'[dbo].[sp_GetGoalTasksById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasksById]
GO
Create   Procedure [dbo].[sp_GetGoalTasksById]
(
@Id int
)
AS
BEGIN
    SELECT 
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.DisplayOrder,
	g.IsActive,
	g.CreatedBy,
	g.CreatedDate,
	g.UpdatedBy,
	g.UpdatedDate,
	g.IsDeleted,
	g.LongTermGoalId as longTermGoalId,
	g.ShortTermGoalId as shortTermId

    FROM 
        GoalTask g
		Where g.Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_InsertFamily]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertFamily]
GO

--exec sp_InsertFamily 2,2,55,'Srinivas','Gupta','Hyderabad','Bowenpally',1,1,1,1,1,2,'234588','9849245478','Srinivas@yahoo.com',2,'984924547','Srikanth',4,2,2,2, '432156789988',2,1,1,3,'2024-03-15',3,'2024-03-15'

Create   Procedure [dbo].[sp_InsertFamily]
(
	@Id int,
	@StudentId int,
	@ParentTypeId int,
	@ParentFirstName nvarchar(512),
	@ParentLastName nvarchar(512),
	@Address1 nvarchar(512),
	@Address2 nvarchar(512),
	@Locality int,
	@CityId int,
	@TalukId int,
	@DistrictId int,
	@StateId int,
	@CountryId int,
	@Pincode nvarchar(10),
	@Phone nvarchar(20),
	@Email nvarchar(512),
	@NumberOfSiblings int,
	@QualificationId int,
	@IncomeTypeId int,
	@OccupationId int,
	@AadharNumber nvarchar(512),
	@CommunicationType int,
	@KYCCompleted bit,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime,
	@RelationName varchar(20),
	@FamilyMedicalHistory nvarchar(max),
	@EmergencyContact bit,
	@IsIEPAccess bit,
	@SingleParent bit = NULL,
	@AadharFrontUrl nvarchar(512) = NULL,
	@AadharBackUrl nvarchar(512) = NULL
)
as
BEGIN
Declare @ParentId int
Declare @MedicalHistory nvarchar(max)
Declare @Siblings int
  -- Insert Family Data ---

  if(@RelationName = 'Father' Or @RelationName = 'Mother')
  Begin
  Select @Address1 = Address1,
         @Address2 = Address2,
		 @Locality = Locality,
		 @CityId = CityId,
		 @TalukId = TalukId,
		 @DistrictId = DistrictId,
		 @StateId = StateId,
		 @CountryId = CountryId,
		 @Pincode = Pincode 
   From Student Where Id = @StudentId

   Select Top 1 @Siblings = NumberOfSiblings,
          @MedicalHistory = FamilyMedicalHistory
		  From Family Where StudentId = @StudentId
   If(@Siblings != 0 or @Siblings != null)
      Begin
	       Set @NumberOfSiblings = 0
	  End
    If(@MedicalHistory != null or @MedicalHistory != '')
      Begin
	       Set @FamilyMedicalHistory = ''
	  End
  End
	 Insert into Family(	    
		StudentId,
		ParentTypeId,
		ParentFirstName,
		ParentLastName,
		Address1,
		Address2,
		Locality,
		CityId,
		TalukId,
		DistrictId,
		StateId,
		CountryId,
		Pincode,
		Phone,
		Email,
		NumberOfSiblings,
		QualificationId,
		IncomeTypeId,
		OccupationId,
		AadharNumber,
		CommunicationType,
		KYCCompleted,
		SingleParent,
		AadharFrontUrl,
		AadharBackUrl,
		IsActive,
		CreatedBy,
		CreatedDate,
		UpdatedBy,
		UpdatedDate,
		IsDeleted,
	    EmergencyContact,
		IsIEPAccess
	 )
	 values
	 ( 
		@StudentId,
		@ParentTypeId,
		@ParentFirstName,
		@ParentLastName,
		@Address1,
		@Address2,
		@Locality,
		@CityId,
		@TalukId,
		@DistrictId,
		@StateId,
		@CountryId,
		@Pincode,
		@Phone,
		@Email,
		@NumberOfSiblings,
		@QualificationId,
		@IncomeTypeId,
		@OccupationId,
		@AadharNumber,
		@CommunicationType,
		@KYCCompleted,
		@SingleParent,
		@AadharFrontUrl,
		@AadharBackUrl,
		1,		
		@CreatedBy,
		GETDATE(),
		@UpdatedBy,
		GETDATE(),0, @EmergencyContact,@IsIEPAccess
	 )


	 Set @ParentId = SCOPE_IDENTITY()


	 INSERT INTO [dbo].[Family_Student_Mapping]
           ([FamilyId]
           ,[StudentId]
           ,[IsActive]
           ,[CreatedBy]
           ,[CreatedDate]
           ,[UpdatedBy]
           ,[UpdatedDate]
           ,[IsDeleted])
     VALUES
           (@ParentId
           ,@StudentId
           ,1
           ,@CreatedBy
           ,GETDATE()
           ,@UpdatedBy
           ,GETDATE()
           ,0)


	 Select @ParentId
END
GO


IF object_ID(N'[dbo].[sp_GetGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasks]
GO

Create   Procedure [dbo].[sp_GetGoalTasks]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'DisplayOrder', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
    SELECT 
	 COUNT(*) OVER() AS TotalRecords,
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.DisplayOrder,
	g.IsActive,
	g.CreatedBy,
	g.CreatedDate,
	g.UpdatedBy,
	g.UpdatedDate,
	g.IsDeleted,
	l.Id as LongTermGoalId,
	s.Id as ShortTermGoalId,
	g.AreaId,
	g.ShortTermGoalId as ShortTermId,
	l.Name as LongTermGoalName,
	s.Name as ShortTermGoalName

    FROM 
        GoalTask g
		Left Join LongTermGoal l on g.LongTermGoalId = l.Id
		Left Join ShortTermGoal s on g.ShortTermGoalId = s.Id
	Where IsNull(g.IsDeleted, 0) = 0   And 
	      IsNull(g.IsActive, 1) = @Status And
		  IsNull(l.IsDeleted, 0) = 0   And 
	      IsNull(l.IsActive, 1) = 1 And
		  IsNull(s.IsDeleted, 0) = 0   And 
	      IsNull(s.IsActive, 1) = 1 And
		 ( @Filter is null or Lower(g.Name) Like '%'+lower(@Filter)+'%'
		  or  Lower(s.Name) Like '%'+lower(@Filter)+'%' )
		  --  or  Lower(l.Name) Like '%'+lower(@Filter)+'%' )
		
		ORDER BY
 	    CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN g.Id END,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN g.Id END desc,
		 CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN g.DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN g.DisplayOrder END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN g.Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN g.Name END desc,
		CASE WHEN @SortBy = 'ShortTermGoal' and @SortDirection = 'asc' THEN s.Name END,
		CASE WHEN @SortBy = 'ShortTermGoal' and @SortDirection = 'desc' THEN s.Name END desc,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'asc' THEN l.Name END,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'desc' THEN l.Name END desc
		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_InsertFacilitiesLookUp]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertFacilitiesLookUp]
GO
--exec sp_InsertFacilitiesLookUp 'Test-2 Facilities',1
Create   Procedure [dbo].[sp_InsertFacilitiesLookUp]
(
@LookupName varchar(512) = null,
@CreatedBy int = 1
)

as

Begin
Insert into Facilities_LookUp values(@LookupName,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)

Select SCOPE_IDENTITY() as Id
End
GO


IF object_ID(N'[dbo].[sp_GetGoalTaskList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTaskList]
GO
Create   Procedure [dbo].[sp_GetGoalTaskList]
AS
BEGIN
	SELECT 
		g.Id,
		g.Name,
		g.AreaId,
		g.ShortTermGoalId as ShortTermId,
		g.LongTermGoalId,
		g.DisplayOrder,
		g.IsActive,
		g.IsDeleted
	FROM GoalTask g
	--left join ShortTermGoal s on s.Id = g.ShortTermGoalId
	--left join LongTermGoal l on l.Id = g.LongTermGoalId
	left join Area a on a.Id = g.AreaId
	WHERE g.IsActive = 1 AND g.IsDeleted = 0 
	Order by g.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_InsertEducatorClassEnrolment]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertEducatorClassEnrolment]
GO

Create   Procedure [dbo].[sp_InsertEducatorClassEnrolment](
    @TeacherId int,
	@AcademicYearId int,
	@ClassTeacherMapping ClassTeacherMapping ReadOnly ,
	@CreatedBy int
)As
Begin

DECLARE @Term1ClassId int
DECLARE @Term2ClassId int
DECLARE @SchoolId int
DECLARE @ClassName nvarchar(512)

 DELETE ece
 FROM EducatorClassEnrolment ece
 INNER JOIN ClassAcademicYearTerm cayt
   ON ece.ClassAcademicYearTermId=cayt.Id
 WHERE ece.EducatorId = @TeacherId AND cayt.AcademicYearId = @AcademicYearId;

 Declare @Count int = 0;
 Select @Count = Count(ClassId) From @ClassTeacherMapping;
 If (@Count > 0 )
 Begin
	 --Insert Into EducatorClassEnrolment
	 --(
		--EducatorId,
		--ClassAcademicYearTermId,		
		--CreatedBy,
		--CreatedDate,
		--UpdatedBy,
		--UpdatedDate,
		--IsDeleted
	 --)
	 --Select @TeacherId, ClassId,@CreatedBy,GetDate(),@CreatedBy,GetDate(),1
	 --From @ClassTeacherMapping


	 DECLARE ClassCursor cursor FOR SELECT ClassId FROM @ClassTeacherMapping 
	OPEN ClassCursor
	FETCH NEXT FROM ClassCursor INTO @Term1ClassId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				SELECT  @ClassName = Name, @SchoolId = SchoolId from ClassAcademicYearTerm Where Id = @Term1ClassId

				SELECT @Term2ClassId = Id from ClassAcademicYearTerm Where SchoolId = @SchoolId 
													AND AcademicYearId = @AcademicYearId
													AND Name = @ClassName
													AND Id != @Term1ClassId

			Insert Into EducatorClassEnrolment
			 (
				EducatorId,
				ClassAcademicYearTermId,		
				CreatedBy,
				CreatedDate,
				UpdatedBy,
				UpdatedDate,
				IsDeleted
			 )
			 VALUES 
			 (@TeacherId, @Term1ClassId,@CreatedBy,GetDate(),@CreatedBy,GetDate(),1),
			 (@TeacherId, @Term2ClassId,@CreatedBy,GetDate(),@CreatedBy,GetDate(),1)

				
			FETCH NEXT FROM ClassCursor INTO @Term1ClassId

		END
		CLOSE ClassCursor
	DEALLOCATE ClassCursor


 End


  
End
GO


IF object_ID(N'[dbo].[sp_GetGoalAreaList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalAreaList]
GO
--exec sp_GetGoalAreaList null
Create   Procedure [dbo].[sp_GetGoalAreaList]
@IsAboveFourteenArea bit null
AS
BEGIN
	SELECT 
		Id,
		Name,
		DisplayOrder,
		IsActive,
		IsDeleted
	FROM Area
	WHERE IsActive = 1 AND IsDeleted = 0
	Order by DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_InsertDistrict]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertDistrict]
GO


-- Create Stored Procedure for Inserting District
Create   Procedure [dbo].[sp_InsertDistrict]
(
	@Id int,
    @Name nvarchar(512),
    --@CityId int = NULL,
    @IsActive bit,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    INSERT INTO District_LookUp
    (
        Name,
        CityId,
        IsActive,
        CreatedBy,
        CreatedDate,
        UpdatedBy,
        UpdatedDate,
        IsDeleted
    )
    VALUES
    (
        @Name,
        --@CityId,
		Null,
        1,
        @CreatedBy,
        GETDATE(),
        @UpdatedBy,
        GETDATE(),
        0
    )
    
    SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetFamilyByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyByStudentId]
GO

Create   Procedure [dbo].[sp_GetFamilyByStudentId]
(
    @Id int
)
AS
BEGIN   
   Select f.*,fsm.Id as FamilyMappingId from Family f 
	   JOIN Family_Student_Mapping fsm on f.Id = fsm.FamilyId
	   where fsm.StudentId = @Id and fsm.IsDeleted = 0 order by SingleParent desc
END
GO


IF object_ID(N'[dbo].[sp_InsertDisabilityType]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertDisabilityType]
GO
Create   Procedure [dbo].[sp_InsertDisabilityType]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into DisabilityType
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetFamilyByPhone]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyByPhone]
GO

Create   Procedure [dbo].[sp_GetFamilyByPhone]
(
    @Phone nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
   Select  top 1 f.* from Family f
				JOIN Family_Student_Mapping fsm ON fsm.FamilyId = f.Id
				JOIN Student s ON s.Id = fsm.StudentId
   where f.Phone = @Phone AND (ISNULL(@SchoolId,'') = '' OR s.SchoolId = @SchoolId) And f.EmergencyContact = 0
END
GO


IF object_ID(N'[dbo].[sp_InsertDisabilitySeverity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertDisabilitySeverity]
GO
Create   Procedure [dbo].[sp_InsertDisabilitySeverity]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into DisabilitySeverity
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetFamilyById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyById]
GO

Create   Procedure [dbo].[sp_GetFamilyById]
(
    @Id int
)
AS
BEGIN   
   Select * from Family where Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_InsertComplianceDocument]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertComplianceDocument]
GO
Create   Procedure [dbo].[sp_InsertComplianceDocument]
(
	@Documents dbo.SchoolDocumentsTable READONLY,
	@CreatedBy int,
	@CreatedDate date
)
As
Begin 
 Insert Into School_Compliance_Documents
 (
	SchoolId,
	DocumentTypeId,
	Url,
	IsActive,
	CreatedBy,
	CreatedDate
 )
 Select
	SchoolId,
	DocumentType,
	Url,
	1,
	@CreatedBy,
	@CreatedDate
 From @Documents;

End
GO


IF object_ID(N'[dbo].[sp_GetFamilyByEmail]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyByEmail]
GO

Create   Procedure [dbo].[sp_GetFamilyByEmail]
(
    @Email nvarchar(1024)
)
AS
BEGIN   
   Select  top 1 * from Family where email = @Email
END
GO


IF object_ID(N'[dbo].[sp_InsertComorbidCondition]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertComorbidCondition]
GO
Create   Procedure [dbo].[sp_InsertComorbidCondition]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN	
	 Insert into ComorbidConditions
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetFamilyByAadhar]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyByAadhar]
GO

Create   Procedure [dbo].[sp_GetFamilyByAadhar]
(
    @Aadhar nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
   Select  top 1 f.* from Family f
				JOIN Family_Student_Mapping fsm ON fsm.FamilyId = f.Id
				JOIN Student s ON s.Id = fsm.StudentId
   where f.AadharNumber = @Aadhar AND (ISNULL(@SchoolId,'') = '' OR s.SchoolId = @SchoolId)
END
GO


IF object_ID(N'[dbo].[sp_InsertClassTeacherMapping]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertClassTeacherMapping]
GO

Create   Procedure [dbo].[sp_InsertClassTeacherMapping](
    @TeacherId int,
	@ClassTeacherMapping ClassTeacherMapping ReadOnly ,
	@CreatedBy int
)As
Begin
 Delete From Class_Teacher_Mapping Where TeacherId = @TeacherId;
 Declare @Count int = 0;
 Select @Count = Count(ClassId) From @ClassTeacherMapping;
 If (@Count > 0 )
 Begin
	 Insert Into Class_Teacher_Mapping
	 (
		ClassId,
		TeacherId,		
		CreatedBy,
		CreatedDate
	 )
	 Select ClassId,@TeacherId,@CreatedBy,GetDate() 
	 From @ClassTeacherMapping
 End


  
End
GO


IF object_ID(N'[dbo].[sp_GetFamilyAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilyAuditLog]
GO
Create   Procedure [dbo].[sp_GetFamilyAuditLog]
(
	@Id int NULL
)
As
Begin
	WITH StudentCountCTE AS (
    SELECT 
        FSM.FamilyId AS ParentId,
        COUNT(S.Id) AS NumberOfStudents
    FROM 
        [dbo].[Family_Student_Mapping] FSM
    JOIN 
        [dbo].[Student] S ON FSM.StudentId = S.Id
    WHERE 
        FSM.IsDeleted = 0 AND S.IsDeleted = 0
    GROUP BY 
        FSM.FamilyId
)
SELECT
    f.Id,
    f.PrevHistoryId AS ParentId,
    f.StudentId,
	s.FirstName AS StudentFirstName, 
	s.LastName AS StudentLastName,
    f.ParentTypeId,
    f.ParentFirstName,
    f.ParentLastName,
    f.Address1,
    f.Address2,
    f.Locality,
    c.Name AS CityName,
    t.Name AS TalukName,
    d.Name AS DistrictName,
    st.Name AS StateName,
    cr.Name AS CountryName,
    f.Pincode,
    f.Phone,
    f.Email,
    --f.NumberOfSiblings,
    f.EmergencyContact,
    f.QualificationId,
    q.Name AS Qualification,
    f.IncomeTypeId,
    i.Name AS IncomeType,
    f.OccupationId,
    f.AadharNumber,
    f.CommunicationType,
    f.KYCCompleted,
    f.FamilyMedicalHistory,
    f.IsActive,
    f.IsIEPAccess,
    au.FirstName + ' ' + au.LastName AS UpdatedBy,
    f.UpdatedDate,
    f.Activity,
    om.[Name] AS Occupation,
    ISNULL(sc.NumberOfStudents, 0) AS NumberOfSiblings -- Include the student count
FROM 
    FamilyHistory f
LEFT JOIN City_LookUp c ON f.CityId = c.Id
LEFT JOIN Taluk_LookUp t ON f.TalukId = t.Id
LEFT JOIN District_LookUp d ON f.DistrictId = d.Id
LEFT JOIN State_LookUp st ON f.StateId = st.Id
LEFT JOIN Country_LookUp cr ON f.CountryId = cr.Id
LEFT JOIN AspNetUsers au ON f.UpdatedBy = au.Id
LEFT JOIN Qualification_LookUp q ON f.QualificationId = q.Id
LEFT JOIN IncomeType_LookUp i ON f.IncomeTypeId = i.Id
LEFT JOIN OccupationMaster om ON f.OccupationId = om.Id
LEFT JOIN Student s ON f.StudentId = s.Id
LEFT JOIN StudentCountCTE sc ON f.ParentId = sc.ParentId -- Join with the CTE to get the student count
WHERE 
    ISNULL(@Id, 0) = 0 OR f.StudentId = @Id
ORDER BY 
    f.Id DESC;
End
GO


IF object_ID(N'[dbo].[sp_InsertClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertClass]
GO
Create   Procedure [dbo].[sp_InsertClass]
(
@Id int,
@SchoolId int,
@ClassName varchar(512),
@StudentCount int,
@BoysCount int,
@GirlsCount int,
@TeacherCount int,
@TeacherStudentRatio varchar(15),
@IsActive bit,
@CreatedBy int,
@UpdatedBy int,
@CreatedDate datetime,
@UpdatedDate datetime
)
as
Begin

-- Insert class data
    INSERT INTO Class(SchoolId, ClassName, StudentCount, BoysCount, GirlsCount, TeacherCount, TeacherStudentRatio, IsActive, CreatedBy,
    CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
    VALUES(@SchoolId, @ClassName, @StudentCount, @BoysCount, @GirlsCount, @TeacherCount, @TeacherStudentRatio, 1, @CreatedBy,
    GETDATE(),@CreatedBy,GETDATE(),0)

    select SCOPE_IDENTITY();
        
End
GO


IF object_ID(N'[dbo].[sp_GetFamilies]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFamilies]
GO

--exec sp_GetFamilies null,1,25,null,null,true
Create   Procedure [dbo].[sp_GetFamilies]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = null
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords,
	    f.Id,
		f.StudentId,
		f.ParentTypeId,	
		f.ParentFirstName,	
		f.ParentLastName,	
		f.Address1,
		f.Address2,	
		f.Locality,	
		f.CityId,	
		f.TalukId,	
		f.DistrictId,
		f.StateId,
		f.CountryId,
		f.Pincode,
		f.Phone,	
		f.QualificationId,
		f.IncomeTypeId,
		f.OccupationId,
		f.AadharNumber,
		f.CommunicationType,
		f.KYCCompleted,
		f.IsActive,	
		f.CreatedBy,	
		f.CreatedDate,	
		f.UpdatedBy,	
		f.UpdatedDate,
		f.IsDeleted,
		f.Email,
		f.NumberOfSiblings,
		f.AadharBackUrl,
		f.AadharFrontUrl,
		st.Name StateName,d.Id DistrictId,d.Name DistrictName, c.Id CityId, c.Name CityName,
	    t.Id TalukId,t.Name TalukName,ct.Name CountryName
		from Family f
		JOIN Family_Student_Mapping fsm on f.Id = fsm.FamilyId
		JOIN Student s on fsm.StudentId = s.Id
		join State_LookUp st on f.StateId = st.Id 
		join City_LookUp c on f.CityId = c.Id 
		join District_LookUp d on f.DistrictId = d.Id 
		join Taluk_LookUp t on f.TalukId = t.Id  
		join Country_LookUp ct on f.CountryId = ct.Id
		where IsNull(f.IsDeleted, 0) = 0 AND IsNull(f.IsActive, 1) = 1 AND EmergencyContact = 0
		AND (@SchoolId = NULL OR s.SchoolId = @SchoolId)
		AND (@condition = '%%' OR f.ParentFirstName Like  @condition OR f.ParentLastName Like @condition)

		GROUP BY
		f.Id,
		f.StudentId,
		f.ParentTypeId,	
		f.ParentFirstName,	
		f.ParentLastName,	
		f.Address1,
		f.Address2,	
		f.Locality,	
		f.CityId,	
		f.TalukId,	
		f.DistrictId,
		f.StateId,
		f.CountryId,
		f.Pincode,
		f.Phone,	
		f.QualificationId,
		f.IncomeTypeId,
		f.OccupationId,
		f.AadharNumber,
		f.CommunicationType,
		f.KYCCompleted,
		f.IsActive,	
		f.CreatedBy,	
		f.CreatedDate,	
		f.UpdatedBy,	
		f.UpdatedDate,
		f.IsDeleted,
		f.Email,
		f.NumberOfSiblings,
		f.AadharBackUrl,
		f.AadharFrontUrl,
		st.Name ,d.Id ,d.Name , c.Id , c.Name ,
	    t.Id ,t.Name ,ct.Name 


		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN f.Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN f.Id END desc,
		CASE WHEN @SortBy = 'ParentFirstName' and @SortDirection = 'asc' THEN f.ParentFirstName END,
		CASE WHEN @SortBy = 'ParentFirstName' and @SortDirection = 'desc' THEN f.ParentFirstName END desc,
		CASE WHEN @SortBy = 'ParentLastName' and @SortDirection = 'asc' THEN f.ParentLastName END,
		CASE WHEN @SortBy = 'ParentLastName' and @SortDirection = 'desc' THEN f.ParentLastName END desc,
		CASE WHEN @SortBy = 'State' and @SortDirection = 'asc' THEN st.Name END,
		CASE WHEN @SortBy = 'State' and @SortDirection = 'desc' THEN st.Name END desc,
		CASE WHEN @SortBy = 'District' and @SortDirection = 'asc' THEN d.Name END,
		CASE WHEN @SortBy = 'District' and @SortDirection = 'desc' THEN d.Name END desc,
		CASE WHEN @SortBy = 'City' and @SortDirection = 'asc' THEN c.Name END,
		CASE WHEN @SortBy = 'City' and @SortDirection = 'desc' THEN c.Name END desc,
		CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'asc' THEN t.Name END,
		CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'desc' THEN t.Name END desc,
		CASE WHEN @SortBy = 'Phone' and @SortDirection = 'asc' THEN f.Phone END,
		CASE WHEN @SortBy = 'Phone' and @SortDirection = 'desc' THEN f.Phone END desc,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN f.IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN f.IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN f.CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN f.CreatedDate END desc

		


		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertCity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertCity]
GO


-- Create Stored Procedure for Inserting City
Create   Procedure [dbo].[sp_InsertCity]
(
	@Id int,
    @Name nvarchar(512),
    @StateId int,
    @DistrictId int,
    @TalukaId int,
    @IsActive bit,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    INSERT INTO City_LookUp
    (
        Name,
        StateId,
        DistrictId,
        TalukaId,
        IsActive,
        CreatedBy,
        CreatedDate,
        UpdatedBy,
        UpdatedDate,
        IsDeleted
    )
    VALUES
    (
        @Name,
        @StateId,
        @DistrictId,
        @TalukaId,
        1,
        @CreatedBy,
        GETDATE(),
        @UpdatedBy,
        GETDATE(),
        0
    )
    
    SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetFacilities]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetFacilities]
GO
Create   Procedure [dbo].[sp_GetFacilities]
(
@Id int 
)
as

Begin
Select * from School_Facilities where SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_InsertCertificationsLookUp]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertCertificationsLookUp]
GO
--exec sp_InsertCertificationsLookUp 'Test-2 Certifications',1
Create   Procedure [dbo].[sp_InsertCertificationsLookUp]
(
@LookupName varchar(512) = null,
@CreatedBy int = 1
)

as

Begin
Insert into Certification_LookUp values(@LookupName,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)

Select SCOPE_IDENTITY() as Id
End
GO


IF object_ID(N'[dbo].[sp_GetEmergencyDetailsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEmergencyDetailsById]
GO

Create   Procedure [dbo].[sp_GetEmergencyDetailsById]
(
    @Id int
)
AS
BEGIN   
   Select * from Family where StudentId = @Id and EmergencyContact = 1
END
GO


IF object_ID(N'[dbo].[sp_InsertArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertArea]
GO
Create   Procedure [dbo].[sp_InsertArea]
(
	@Id int,
	@Name nvarchar(512),
	@DisplayOrder int,
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	Declare @AreaId int
	 Insert into Area
	 (
		  Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
END
GO


IF object_ID(N'[dbo].[sp_GetEmailTemplates]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEmailTemplates]
GO
Create   Procedure [dbo].[sp_GetEmailTemplates]

as

Begin
Select * from EmailTemplate Where IsActive = 1 and IsDeleted = 0
End
GO


IF object_ID(N'[dbo].[sp_InsertAffiliationsLookUp]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertAffiliationsLookUp]
GO
--exec sp_InsertAffiliationsLookUp 'Test-3 Affiliations',1
Create   Procedure [dbo].[sp_InsertAffiliationsLookUp]
(
@LookupName varchar(512) = null,
@CreatedBy int = 1
)

as

Begin
Insert into Affiliation_LookUp values(@LookupName,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)

Select SCOPE_IDENTITY() as Id
End
GO


IF object_ID(N'[dbo].[sp_GetEducatorLogs]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEducatorLogs]
GO

Create   Procedure [dbo].[sp_GetEducatorLogs] (
	@TeacherId VARCHAR(5000) NULL
	,@ReportType NVARCHAR(25)
	,@SchoolId INT = 0
	,@AcademicYear NVARCHAR(25)
	,@TermId INT = 0
	,@ClassId INT = 0
	)
AS
BEGIN
	SELECT Name
		,EducatorId
		,ClassName
		,LastUpdatedBy
		,LastUpdatedOn
		,LastLoggedOn
	FROM (
		SELECT eh.Name
			,eh.EducatorId
			,eh.Email
			,ISNULL(
    (
        SELECT STRING_AGG(Name, ', ') 
        FROM (
            SELECT DISTINCT c.Name
            FROM EducatorClassEnrolment ect
            INNER JOIN ClassAcademicYearTerm c ON c.Id = ect.ClassAcademicYearTermId
            INNER JOIN AcademicYear ay ON ay.Id = c.AcademicYearId
            WHERE ect.EducatorId = eh.EducatorId
            AND (ISNULL(@AcademicYear, '') = '' OR ay.Name = @AcademicYear)
        ) AS DistinctNames
    ),
    'Not Assigned'
) AS ClassName

			--,isNull(c.Name, 'Not Assigned') AS ClassName
			--,ISNULL(
   --             (
   --                 SELECT STRING_AGG(c.Name, ', ') 
   --                 FROM EducatorClassEnrolment ect
   --                 INNER JOIN ClassAcademicYearTerm c ON c.Id = ect.ClassAcademicYearTermId
			--		INNER JOIN AcademicYear ay on ay.Id = c.AcademicYearId
   --                 WHERE ect.EducatorId = eh.EducatorId
			--		AND (ISNULL(@AcademicYear, '') = '' OR ay.Name = @AcademicYear)
   --             ),
   --             'Not Assigned'
   --         ) AS ClassName
			,eh.HistoryUpdatedBy AS LastUpdatedBy
			,eh.UpdatedDate AS LastUpdatedOn
			--,eh.HistoryCreatedDate AS LastLoggedOn
			,u.LastLoginDate as LastLoggedOn
			,ROW_Number() OVER (
				PARTITION BY eh.EducatorId ORDER BY e.UpdatedDate
				) RankId
		FROM EducatorHistory eh
		INNER JOIN Educator e ON e.id = eh.EducatorId
		INNER JOIN AspNetUsers u on e.Email = u.Email
		LEFT JOIN EducatorClassEnrolment ct ON e.Id = ct.EducatorId
		LEFT JOIN ClassAcademicYearTerm c ON c.Id = ct.ClassAcademicYearTermId
		INNER JOIN AcademicYear ay on ay.Id = c.AcademicYearId

		WHERE isnull(e.IsActive, 0) = 1
			AND isnull(e.IsDeleted, 0) = 0 
			AND (ISNULL(@SchoolId, 0) = 0 OR e.schoolid = @SchoolId)
			AND (ISNULL(@AcademicYear, '') = '' OR ay.Name = @AcademicYear)
		) T
	WHERE T.RankId = 1 
		AND (
			@TeacherId = '0' 
			OR EducatorId IN (
				SELECT cast(value AS INT)
				FROM STRING_SPLIT(@TeacherId, ',')
				)
			)
	ORDER BY EducatorId
END
GO


IF object_ID(N'[dbo].[sp_InsertActivityTrackerDocument]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertActivityTrackerDocument]
GO
Create   Procedure [dbo].[sp_InsertActivityTrackerDocument]
(
	@StudentId int,
	@AcademicYear varchar(25),
	@TermId int,
	@ShortTermGoalId int,
	@Url nvarchar(max),
	@CreatedBy int
)
As
Begin
	 Insert Into StudentActivityTracker_Documents(
		StudentId,
		AcademicYear,
		TermId,
		ShortTermGoalId,
		Url,
		IsActive,
		CreatedBy,
		CreatedDate
	 )
	 Values(
		@StudentId,
		@AcademicYear,
		@TermId,
		@ShortTermGoalId,
		@Url,
		1,
		@CreatedBy,
		getdate()
	 );
	 Select SCOPE_IDENTITY();
End
GO


IF object_ID(N'[dbo].[sp_GetEducatorEnrollments]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEducatorEnrollments]
GO

Create   Procedure [dbo].[sp_GetEducatorEnrollments] (@Id INT)

AS

BEGIN
  SELECT
   *,
   cayt.Name AS 'ClassName',
   t.Name AS 'TermName',
   ay.Name AS 'AcademicYearName',
   ece.IsCurrentActive as [IsTeacherClassEnrolmentActive],
   ece.Id as [TeacherClassEnrolmentId]
  FROM EducatorClassEnrolment ece
  JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
  JOIN Term t on t.Id = cayt.TermId
  JOIN AcademicYear ay on ay.Id = cayt.AcademicYearId
    
  WHERE EducatorId = @Id
  ORDER BY ece.CreatedDate  asc

END
GO


IF object_ID(N'[dbo].[sp_InsertActivityTracker_v2]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertActivityTracker_v2]
GO
Create   Procedure [dbo].[sp_InsertActivityTracker_v2](    
  @Id int,    
  @StudentId int,     
  @AcademicYear nvarchar(25),    
  @TermId int,    
  @MajorImprovements nvarchar(max),    
  @AreasToBeImprovedOnNextYear nvarchar(max),    
  @BehaviouralObservations nvarchar(max),     
  @CreatedBy int,    
  @CreatedDate datetime,    
  @UpdatedBy int,    
  @UpdatedDate datetime,    
  @IsActive bit,
  @ClassAcademicYearTermId int,
  @IsFreeze bit,
  @PresentDays int,
  @TotalDays int,
  @Notes nvarchar(max)
)As    
Begin    
    Declare @TrackerId int = 0;    
 Insert Into StudentActivityTracker    
  (    
      StudentId,    
   AcademicYear,    
   TermId,    
   MajorImprovements,    
   AreasToBeImprovedOnNextYear,    
   BehaviouralObservations,       
   IsDeleted,    
   CreatedBy,    
   CreatedDate,  
   UpdatedDate,
   ClassAcademicYearTermId,
   IsFreeze,
   PresentDays,
   TotalDays,
   Notes
  )    
  Values    
  (    
      @StudentId,    
   @AcademicYear,    
   @TermId,    
   @MajorImprovements,    
   @AreasToBeImprovedOnNextYear,    
   @BehaviouralObservations,     
   0,    
   @CreatedBy,    
   GETDATE(),  
   GETDATE(),
   @ClassAcademicYearTermId,
   @IsFreeze,
   @PresentDays,
   @TotalDays,
   @Notes
  );    
     Set @TrackerId = SCOPE_IDENTITY();    
  select @TrackerId;    
End
GO


IF object_ID(N'[dbo].[sp_GetEducatorClassList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEducatorClassList]
GO
Create   Procedure [dbo].[sp_GetEducatorClassList](
  @SchoolId int,
  @TeacherId int
)As
Begin
	Select 
		c.Id,
		c.ClassName As Name,
		Case When IsNUll(ctm.Id,0) > 0 Then 1 Else 0 End As IsSelected		
	From Class c
	     Left Join School s On c.SchoolId = s.Id 
		 Left Join Class_Teacher_Mapping ctm On c.Id = ctm.ClassId And ctm.TeacherId = @TeacherId 
	Where c.SchoolId = @SchoolId And IsNUll(s.IsDeleted,0) = 0 And s.IsActive = 1 And IsNUll(c.IsDeleted,0) = 0 AND c.IsActive = 1
	Order By c.Id Asc
	
End
GO


IF object_ID(N'[dbo].[sp_InsertActivityTracker]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertActivityTracker]
GO
Create   Procedure [dbo].[sp_InsertActivityTracker](
  @Id int,
  @StudentId int, 
  @AcademicYear nvarchar(25),
  @TermId int,
  @MajorImprovements nvarchar(max),
  @AreasToBeImprovedOnNextYear nvarchar(max),
  @BehaviouralObservations nvarchar(max), 
  @CreatedBy int,
  @CreatedDate datetime,
  @UpdatedBy int,
  @UpdatedDate datetime,
  @IsActive bit,
  @PresentDays int,
  @TotalDays int,
  @Notes nvarchar(max),
  @IsFreeze bit,
  @ClassAcademicYearTermId int
)As
Begin
    Declare @TrackerId int = 0;
	Insert Into StudentActivityTracker
		(
		    StudentId,
			AcademicYear,
			TermId,
			MajorImprovements,
			AreasToBeImprovedOnNextYear,
			BehaviouralObservations,			
			PresentDays,
			TotalDays,
			Notes,
			ClassAcademicYearTermId,
			IsFreeze,
			IsDeleted,
			CreatedBy,
			CreatedDate
		)
		Values
		(
	    	@StudentId,
			@AcademicYear,
			@TermId,
			@MajorImprovements,
			@AreasToBeImprovedOnNextYear,
			@BehaviouralObservations,	
			@PresentDays,
			@TotalDays,
			@Notes,
			@IsFreeze,
			@ClassAcademicYearTermId,
			0,
			@CreatedBy,
			@CreatedDate
		);
	    Set @TrackerId = SCOPE_IDENTITY();
		select @TrackerId;
End
GO


IF object_ID(N'[dbo].[sp_GetEducatorAcademicYearClassList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetEducatorAcademicYearClassList]
GO
Create   Procedure [dbo].[sp_GetEducatorAcademicYearClassList](
  @SchoolId int,
  @AcademicYearId int,
  @TeacherId int
)As
Begin

	declare @ClassAcademicYearTermTable table
	(
		Id int,
		ClassName nvarchar(255)
	)


	INSERT @ClassAcademicYearTermTable Select Id, name
	from (select  COUNT(*) OVER() AS TotalRecords, cayt.Id
	  ,cayt.[Name]
      ,cayt.[NiepidClassId]
      ,cayt.[TermId]
      ,cayt.[AcademicYearId]
      ,cayt.[SchoolId]
      ,cayt.[IsActive]
      ,cayt.[CreatedBy]
      ,cayt.[CreatedDate]
      ,cayt.[UpdatedBy]
      ,cayt.[UpdatedDate]
      ,cayt.[IsDeleted]
	  ,RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId
from ClassAcademicYearTerm cayt
where cayt.SchoolId = @SchoolId AND cayt.AcademicYearId = @AcademicYearId AND IsNull(cayt.IsDeleted, 0) = 0 
)t
where 
    RankId = 1

	Select 
		c.Id,
		c.ClassName As Name,
		Case When IsNUll(ece.Id,0) > 0 Then		1 Else 0 End As IsSelected		
	From @ClassAcademicYearTermTable c
		 Left Join EducatorClassEnrolment ece On c.Id = ece.ClassAcademicYearTermId And ece.EducatorId = @TeacherId 
	Order By c.Id Asc
	
End
GO


IF object_ID(N'[dbo].[sp_InsertAccessToken]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertAccessToken]
GO
Create   Procedure [dbo].[sp_InsertAccessToken]
	@UserId int,
	@AccessToken nvarchar(max),
	@RefreshToken nvarchar(max),
	@IssuedDateTime datetime,
	@AccessTokenExpireDate datetime,
	@RefreshTokenExpireDate datetime
AS
INSERT INTO AccessTokens 
(
	UserId,
	AccessToken,
	RefreshToken,
	IssuedDateTime,
	AccessTokenExpireDate,
	RefreshTokenExpireDate
)
VALUES
(
	@UserId,
	@AccessToken,
	@RefreshToken,
	@IssuedDateTime,
	@AccessTokenExpireDate,
	@RefreshTokenExpireDate
)
SELECT SCOPE_IDENTITY() As Id
GO


IF object_ID(N'[dbo].[sp_GetDistricts]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDistricts]
GO


-- Create Stored Procedure for Retrieving Districts
Create   Procedure [dbo].[sp_GetDistricts]
(
    @Filter varchar(512) = null,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'desc',
    @Status bit = true
   -- @CityId int = NULL -- Add CityId as a parameter for filtering by city
)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
    IF (@Filter is null)
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    SELECT COUNT(*) OVER() AS TotalRecords,
          Id,
          Name,
          --CityId,
          IsActive,
          CreatedBy,
          CreatedDate,
          UpdatedBy,
          UpdatedDate,
          IsDeleted
    FROM District_LookUp 
    WHERE IsNull(IsDeleted, 0) = 0 
          AND IsNull(IsActive, 1) = @Status 
          --AND (COALESCE(@CityId, CityId) = CityId) -- Filter by CityId
          AND (@Filter IS NULL OR LOWER(Name) LIKE LOWER(@condition))

    ORDER BY
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN Id END DESC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'asc' THEN Name END ASC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'desc' THEN Name END DESC,
        --CASE WHEN @SortBy = 'CityId' AND @SortDirection = 'asc' THEN CityId END ASC,
        --CASE WHEN @SortBy = 'CityId' AND @SortDirection = 'desc' THEN CityId END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN CreatedDate END DESC

    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_InsertAcademicYearClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertAcademicYearClasses]
GO
Create   Procedure [dbo].[sp_InsertAcademicYearClasses]
(

@SchoolId int,
@AcademicYearClasses dbo.AcademicYearClassesTable READONLY,
@CreatedBy int,  
--@CreatedDate datetime,  
@UpdatedBy int  
--@UpdatedDate datetime  
)
as
BEGIN

Declare @Id int
Declare @AcademicYearId int
Declare @Name varchar(512)
Declare @NiepidClassId int

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	DECLARE AcademicYearClassCursor cursor FOR SELECT Id, AcademicYearId, Name, NiepidClassId  FROM @AcademicYearClasses 
	OPEN AcademicYearClassCursor
	FETCH NEXT FROM AcademicYearClassCursor INTO @Id, @AcademicYearId, @Name, @NiepidClassId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				DECLARE TermCursor cursor FOR SELECT Id FROM [Term] Where SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId 
				OPEN TermCursor
				FETCH NEXT FROM TermCursor INTO @TermId
					WHILE @@FETCH_STATUS = 0
					BEGIN
					
							 INSERT INTO ClassAcademicYearTerm(SchoolId,AcademicYearId, TermId, Name, NiepidClassId,
							   IsActive, CreatedBy, CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)

								VALUES(@SchoolId, @AcademicYearId, @TermId, @Name, @NiepidClassId,
								1, @CreatedBy, GETDATE(),@CreatedBy,GETDATE(),0)
						
								FETCH NEXT FROM TermCursor INTO @TermId
								INSERT INTO @IdTable (Id) SELECT SCOPE_IDENTITY();
					END
					CLOSE TermCursor
				DEALLOCATE TermCursor 
				
			FETCH NEXT FROM AcademicYearClassCursor INTO @Id, @AcademicYearId, @Name, @NiepidClassId

		END
		CLOSE AcademicYearClassCursor
	DEALLOCATE AcademicYearClassCursor 
	   	 

		 Select * FROM ClassAcademicYearTerm Where Id in ( SELECT * FROM @IdTable)

		

END
GO


IF object_ID(N'[dbo].[sp_GetDistrictById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDistrictById]
GO


-- Create Stored Procedure for Getting District by Id
Create   Procedure [dbo].[sp_GetDistrictById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        District_LookUp
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_InsertAcademicYearClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertAcademicYearClass]
GO
Create   Procedure [dbo].[sp_InsertAcademicYearClass]
(
@Id int,
@Name varchar(512),
@NiepidClassId int,
@AcademicYearId int,
@SchoolId int,
@IsActive bit,  
@CreatedBy int,  
@CreatedDate datetime,  
@UpdatedBy int,  
@UpdatedDate datetime  
)
as
BEGIN

Declare @count varchar(512)
Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---


	DECLARE TermCursor cursor FOR SELECT Id FROM [Term] Where SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId 
	OPEN TermCursor
	FETCH NEXT FROM TermCursor INTO @TermId
		WHILE @@FETCH_STATUS = 0
		BEGIN
					
				 INSERT INTO ClassAcademicYearTerm(SchoolId,AcademicYearId, TermId, Name, NiepidClassId,
				   IsActive, CreatedBy, CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)

					VALUES(@SchoolId, @AcademicYearId, @TermId, @Name, @NiepidClassId,
					1, @CreatedBy, GETDATE(),@CreatedBy,GETDATE(),0)
						
					FETCH NEXT FROM TermCursor INTO @TermId
					INSERT INTO @IdTable (Id) SELECT SCOPE_IDENTITY();
		END
		CLOSE TermCursor
	DEALLOCATE TermCursor 

	   	 
		 SELECT top 1 * FROM @IdTable order by Id

END
GO


IF object_ID(N'[dbo].[sp_GetDisabilityTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDisabilityTypes]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetDisabilityTypes]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from DisabilityType Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')	
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_InsertAcademicYear]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertAcademicYear]
GO
Create   Procedure [dbo].[sp_InsertAcademicYear]
(
@Id int,
@SchoolId int,
@Name varchar(512),
@Abbreviation varchar(512),
@StartDate datetime,
@EndDate datetime,
@Term1StartDate datetime,
@Term1EndDate datetime,
@Term2StartDate datetime,
@Term2EndDate datetime,
@IsCurrentActive bit,
@IsActive bit,
@CreatedBy int,
@UpdatedBy int,
@CreatedDate datetime,
@UpdatedDate datetime
)
as
Begin

DECLARE @AcademicYearId INT

-- Insert class data
    INSERT INTO AcademicYear(SchoolId, Name, Abbreviation, StartDate, EndDate, IsCurrentActive, IsActive, CreatedBy,
    CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
    VALUES(@SchoolId, @Name, @Abbreviation, @StartDate, @EndDate, @IsCurrentActive, 1, @CreatedBy,
    GETDATE(),@CreatedBy,GETDATE(),0)

    select @AcademicYearId = SCOPE_IDENTITY();
       
	INSERT INTO [dbo].[Term]
           ([Name],[IsCurrentActive],[StartDate],[EndDate],[AcademicYearId],[SchoolId]
           ,[IsActive],[CreatedBy],[CreatedDate],[UpdatedBy],[UpdatedDate],[IsDeleted])
     VALUES
			('Term 1', 0, @Term1StartDate, @Term1EndDate, @AcademicYearId,@SchoolId,  
			 1, @CreatedBy,    GETDATE(),@CreatedBy,GETDATE(),0),
			('Term 2', 0, @Term2StartDate, @Term2EndDate, @AcademicYearId,@SchoolId,  
			 1, @CreatedBy,    GETDATE(),@CreatedBy,GETDATE(),0)

	Select @AcademicYearId
End
GO


IF object_ID(N'[dbo].[sp_GetDisabilityTypeById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDisabilityTypeById]
GO
Create   Procedure [dbo].[sp_GetDisabilityTypeById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        DisabilityType
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_HomeTeacherDashboard]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_HomeTeacherDashboard]
GO

Create   Procedure [dbo].[sp_HomeTeacherDashboard]
(
@TeacherId int = null,
@AcademicYear NVARCHAR(25) = null,
@SchoolId int = null
)
as
BEGIN
DECLARE @ClassAcademicYearClassTbl TABLE(Id int,ClassName nvarchar(50))
DECLARE @DashboardStudentTbl TABLE(Id int)


DECLARE @TeacherDashboardTbl TABLE(Id int Identity(1,1), ClassId int, ClassName NVARCHAR(1024),
						TotClassStudents int, TotATFrozonStudents int)


Declare @ClassId int
Declare @ClassName nvarchar(512)
Declare @TotClassStudents int
Declare @TotATFrozonStudents int
DECLARE @currentUserEmail varchar(1000)
DECLARE @EducatorId int 


		INSERT INTO @ClassAcademicYearClassTbl (Id,ClassName) 
		--Select cayt.Id,cayt.Name FROM EducatorClassEnrolment ece 
		--		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		--		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		--		   Where ece.EducatorId = @TeacherId AND ay.Name = '2024-2025'
		--		   and cayt.isactive = 1 and cayt.isdeleted = 0

			--Select cayt.Id, Concat(cayt.Name,' : ',t.Name)Name from
			Select cayt.Id, cayt.Name As Name from
				  ClassAcademicYearTerm cayt 
				  JOIN Term t on t.id = cayt.termId
				  JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
				  --Where ay.Name = '2024-2025' and cayt.SchoolId = @SchoolId
				  Where ay.Name = @AcademicYear and cayt.SchoolId = @SchoolId
				  and cayt.isactive = 1 and cayt.isdeleted = 0

		DECLARE ClassCursor cursor FOR SELECT Id, ClassName FROM @ClassAcademicYearClassTbl 
		OPEN ClassCursor
		FETCH NEXT FROM ClassCursor INTO @ClassId, @ClassName
			WHILE @@FETCH_STATUS = 0
			BEGIN
				
				If @TeacherId IS NOT NULL AND @TeacherId != 0
				BEGIN
					SELECT @currentUserEmail = Email From AspNetUsers Where Id = @TeacherId
					SELECT TOP 1  @EducatorId = e.Id FROM EducatorClassEnrolment ece 
					JOIN Educator e on ece.EducatorId = e.Id 
					JOIN ClassAcademicYearTerm cayt on ece.ClassAcademicYearTermId = cayt.Id
						Where e.Email = @currentUserEmail 
						AND cayt.IsActive = 1 and ISNULL(cayt.IsDeleted,0) = 0

					--Select @TotClassStudents = ISNULL(COUNT(DISTINCT sce.ClassAcademicYearTermId),0) 
					Select @TotClassStudents = ISNULL(COUNT(*),0) 
					from StudentClassEnrolment sce
					inner join ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
					inner join EducatorClassEnrolment ece on ece.ClassAcademicYearTermId = sce.ClassAcademicYearTermId
					inner join Student s on s.Id = sce.StudentId
					inner join Educator e on e.Id = ece.EducatorId
					where sce.ClassAcademicYearTermId = @ClassId and sce.IsDeleted = 0 and cayt.SchoolId = @SchoolId
					and cayt.IsActive = 1 and cayt.IsDeleted = 0 and s.IsActive = 1
					and s.IsDeleted = 0 and ece.EducatorId = @EducatorId and e.IsActive = 1 and e.IsDeleted = 0
					and sce.IsCurrentActive = 1

					--Select @TotATFrozonStudents = ISNULL(COUNT(DISTINCT sat.ClassAcademicYearTermId),0) from StudentActivityTracker sat
					Select @TotATFrozonStudents = ISNULL(COUNT(*),0) from StudentActivityTracker sat
					inner join ClassAcademicYearTerm cayt on cayt.Id = sat.ClassAcademicYearTermId
					inner join EducatorClassEnrolment ece on ece.ClassAcademicYearTermId = sat.ClassAcademicYearTermId
					inner join Educator e on e.Id = ece.EducatorId
					inner join Student s on s.Id = sat.StudentId
					where sat.ClassAcademicYearTermId = @ClassId and sat.IsFreeze = 1
					and cayt.IsActive = 1 and cayt.IsDeleted = 0 and cayt.SchoolId = @SchoolId
					and sat.IsDeleted = 0 and ece.EducatorId = @EducatorId and e.IsActive = 1 and e.IsDeleted = 0
					and s.IsActive = 1 and s.IsDeleted = 0
					
				END
				ELSE
				BEGIN
					Select @TotClassStudents = ISNULL(COUNT(*),0) 
					from StudentClassEnrolment sce
					inner join ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
					inner join Student s on s.Id = sce.StudentId
					where sce.ClassAcademicYearTermId = @ClassId and cayt.SchoolId = @SchoolId
					and cayt.IsActive = 1 and cayt.IsDeleted = 0 and sce.IsDeleted = 0 and s.IsActive = 1
					and s.IsDeleted = 0 and sce.IsCurrentActive = 1

					Select @TotATFrozonStudents = ISNULL(COUNT(*),0) from StudentActivityTracker sat
					inner join ClassAcademicYearTerm cayt on cayt.Id = sat.ClassAcademicYearTermId
					inner join Student s on s.Id = sat.StudentId
					where sat.ClassAcademicYearTermId = @ClassId and sat.IsFreeze = 1
					and cayt.IsActive = 1 and cayt.IsDeleted = 0 and cayt.SchoolId = @SchoolId
					and sat.IsDeleted = 0 and s.IsActive = 1 and s.IsDeleted = 0
				END

				

				 Insert into @TeacherDashboardTbl (ClassId,ClassName,TotClassStudents,TotATFrozonStudents)Values
												  (@ClassId,@ClassName,@TotClassStudents,@TotATFrozonStudents )				
				FETCH NEXT FROM ClassCursor INTO  @ClassId, @ClassName
			END
			CLOSE ClassCursor
		DEALLOCATE ClassCursor 	   	 

	--SELECT * FROM @TeacherDashboardTbl	
	SELECT 1 AS ClassId, 
	ClassName, SUM(TotClassStudents) AS TotClassStudents, 
	SUM(TotATFrozonStudents) AS TotATFrozonStudents 
	FROM @TeacherDashboardTbl GROUP BY ClassName
END
GO


IF object_ID(N'[dbo].[sp_GetDisabilitySeverityTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDisabilitySeverityTypes]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetDisabilitySeverityTypes]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from DisabilitySeverity Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')	
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_HomeDashboard]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_HomeDashboard]
GO
Create   Procedure [dbo].[sp_HomeDashboard]
(
@TeacherId int = null,
@SchoolId int = null,
@AcademicYear NVARCHAR(25) = null
)
As
BEGIN


DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @Dashboardtbl TABLE(Id int Identity(1,1),TotSchoolCount int, TotStudentCount int, TotTeacherCount int, TotSchoolStudents int,
                         TotSchoolTeachers int, TotSchoolAdmins int, TotClass1Students int, TotClass2Students int, TotATFrozonStudents int )

Declare @TotSchoolCount int
Declare @TotStudentCount int
Declare @TotTeacherCount int
Declare @TotSchoolStudents int
Declare @TotSchoolTeachers int
Declare @TotSchoolAdmins int
Declare @TotClass1Students int
Declare @TotClass2Students int
Declare @TotATFrozonStudents int

    Select @TotSchoolCount = ISNULL(COUNT(*),0) from School where isactive = 1 and isdeleted = 0
	Select @TotStudentCount = ISNULL(COUNT(*),0) from Student where isactive = 1 and isdeleted = 0
	Select @TotTeacherCount = ISNULL(COUNT(*),0) from Educator where isactive = 1 and isdeleted = 0

	--Select @TotSchoolStudents = ISNULL(COUNT(*),0) from Student where isactive = 1 and isdeleted = 0 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)
	SELECT @TotSchoolStudents = ISNULL(COUNT(*), 0)
	FROM (
		SELECT s.Id
		FROM Student s
		INNER JOIN StudentClassEnrolment sce ON sce.StudentId = s.Id
		INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		INNER JOIN AcademicYear ay ON ay.Id = cayt.AcademicYearId
		WHERE s.isactive = 1 AND s.isdeleted = 0
		AND (ISNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId)
		AND (ISNULL(@AcademicYear, '') = '' OR ay.Name = @AcademicYear)
		GROUP BY s.Id, s.FirstName
	) AS subquery
	--Select @TotSchoolTeachers = ISNULL(COUNT(*),0) from Educator where isactive = 1 and isdeleted = 0 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)
	SELECT @TotSchoolTeachers = COUNT(*)
	FROM (
	select e.Id
	from Educator e
	inner join EducatorClassEnrolment ece on ece.EducatorId = e.Id
	inner join ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
	inner join AcademicYear ay on ay.Id = cayt.AcademicYearId
	where e.isactive = 1 and e.isdeleted = 0 
	and (Isnull(@SchoolId,0) = 0 or e.SchoolId = @SchoolId)
	AND (ISNULL(@AcademicYear, '') = '' OR ay.Name = @AcademicYear)
	GROUP BY e.Id
	) AS subquery
	--Select @TotSchoolAdmins = ISNULL(COUNT(*),0) from Educator where isactive = 1 and isdeleted = 0 and isadmin = 1 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)
	select @TotSchoolAdmins = ISNULL(COUNT(*), 0) from AspNetUsers anu
	inner join UserRoles ur on ur.UserId = anu.Id
	inner join Role r on r.Id = ur.RoleId
	where (Isnull(@SchoolId,0) = 0 or anu.SchoolId = @SchoolId) 
	and r.Id = 2
	and anu.IsActive = 1 and anu.IsDeleted = 0
	and anu.EmailConfirmed = 1;

	Select @TotClass1Students = ISNULL(COUNT(*),0) from Student where isactive = 1 and isdeleted = 0 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)
	Select @TotClass2Students = ISNULL(COUNT(*),0) from Educator where isactive = 1 and isdeleted = 0 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)
	Select @TotATFrozonStudents = ISNULL(COUNT(*),0) from Educator where isactive = 1 and isdeleted = 0 and isadmin = 1 and (Isnull(@SchoolId,0) = 0 or SchoolId = @SchoolId)

	Insert into @Dashboardtbl(TotSchoolCount,TotStudentCount,TotTeacherCount,TotSchoolStudents,TotSchoolTeachers,
	                          TotSchoolAdmins,TotClass1Students,TotClass2Students,TotATFrozonStudents) Values
							  (@TotSchoolCount,@TotStudentCount,@TotTeacherCount,@TotSchoolStudents,@TotSchoolTeachers,
							  @TotSchoolAdmins,@TotClass1Students,@TotClass2Students,@TotATFrozonStudents)

     Select * from @Dashboardtbl
	 
END
GO


IF object_ID(N'[dbo].[sp_GetDisabilitySeverityTypeById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetDisabilitySeverityTypeById]
GO
Create   Procedure [dbo].[sp_GetDisabilitySeverityTypeById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        DisabilitySeverity
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_GovernanceStudentRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStudentRpt]
GO

Create   Procedure [dbo].[sp_GovernanceStudentRpt] (
	@ReportType NVARCHAR(25)
	,@SchoolId INT = 0
	,@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(2000) NULL
	)
AS
BEGIN
	IF (@ReportType = 'Schools')
	BEGIN
		SELECT name AS [label]
			,count(isnull(id, 0)) AS [Count]
		FROM (
			SELECT sd.id
				,isnull(sh.name, 'not ssigned') name
				,st.Id AS stateid
			FROM school sh
			INNER JOIN student sd ON sh.id = sd.schoolid
				AND sd.isactive = 1
				AND sd.isdeleted = 0 --and sd.id is not null
			INNER JOIN state_lookup st ON st.id = sh.stateid
				AND st.isactive = 1
				AND st.isdeleted = 0
			INNER JOIN (
				SELECT F.StudentId
					,IsNull(max(IncomeTypeId), 0) incometype
				FROM Family f
				WHERE f.IsActive = 1
					AND IsNull(f.IsDeleted, 0) = 0
				GROUP BY f.StudentId
				) tr ON tr.StudentId = sd.id
			LEFT JOIN (
				SELECT ClassAcademicYearTermId
					,StudentId
				FROM StudentClassEnrolment
				WHERE iscurrentactive = 1
				) sce ON sce.StudentId = sd.Id
			LEFT JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
			WHERE sh.isactive = 1
				AND sh.isdeleted = 0
				AND (
					isnull(@stateid, 0) = 0
					OR st.id = @stateid
					)
				AND (
					isnull(@GenderId, 0) = 0
					OR sd.genderId = @GenderId
					)
				AND (
					Isnull(@SchoolIds, '0') = '0'
					OR sh.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@SchoolIds, ',')
						)
					AND (
						isnull(@ClassIds, '0') = '0'
						OR cayt.NiepidClassId IN (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							)
						)
					)
			) cd
		GROUP BY name
		ORDER BY [Count] DESC
	END
	ELSE IF (@ReportType = 'States')
	BEGIN
		SELECT name AS [label]
			,count(isnull(id, 0)) AS [Count]
		FROM (
			SELECT st.Id
				,isnull(st.name, 'Not Assigned') name
			FROM school sh
			INNER JOIN student sd ON sh.id = sd.schoolid
				AND sd.isactive = 1
				AND sd.isdeleted = 0 --and sd.id is not null
			INNER JOIN state_lookup st ON st.id = sh.stateid
				AND st.isactive = 1
				AND st.isdeleted = 0
			INNER JOIN (
				SELECT f.StudentId
					,IsNull(max(IncomeTypeId), 0) incometype
				FROM Family f
				WHERE f.IsActive = 1
					AND IsNull(f.IsDeleted, 0) = 0
				GROUP BY f.StudentId
				) it ON it.StudentId = sd.id
			LEFT JOIN (
				SELECT ClassAcademicYearTermId
					,StudentId
				FROM StudentClassEnrolment
				WHERE iscurrentactive = 1
				) sce ON sce.StudentId = sd.Id
			LEFT JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
			WHERE sh.isactive = 1
				AND sh.isdeleted = 0
				AND (
					isnull(@stateid, 0) = 0
					OR st.id = @stateid
					)
				AND (
					isnull(@GenderId, 0) = 0
					OR sd.genderId = @GenderId
					)
				AND (
					Isnull(@SchoolIds, '0') = '0'
					OR sh.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@SchoolIds, ',')
						)
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
			) cd
		GROUP BY name
		ORDER BY [Count] DESC
	END
	ELSE
		WITH Student_CTE (
			StudentId
			,StudentName
			,IncomeGroup
			,AgeGroup
			,Gender
			,DisabilityType
			,DisabilityLevel
			,Comorbidity
			,Districts
			,Pincode
			)
		AS (
			SELECT S.Id AS StudentId
				,(IsNull(S.FirstName, '') + ' ' + IsNull(S.LastName, '')) AS StudentName
				,IsNull((
						SELECT IL.Description
						FROM IncomeType_LookUp IL
						WHERE IL.Id = (
								SELECT Max(IncomeTypeId)
								FROM Family F
								WHERE F.StudentId = S.Id
									AND F.IsActive = 1
									AND IsNull(F.IsDeleted, 0) = 0
									AND IL.IsActive = 1
								)
						), 'Not Assigned') AS IncomeGroup
				,CASE 
					WHEN (datediff(year, S.DOB, getdate()) < 11)
						THEN '05 to 10'
					WHEN (datediff(year, S.DOB, getdate()) < 16)
						THEN '10 to 15'
					ELSE '15 And Above'
					END AS AgeGroup
				,CASE 
					WHEN S.GenderId = 1
						THEN 'Male'
					WHEN S.GenderId = 2
						THEN 'Female'
					ELSE 'Transgender'
					END AS Gender
				,IsNull(dt.Name, 'Not Assigned') AS [DisabilityType]
				,IsNull(ds.Name, 'Not Assigned') AS [DisabilityLevel]
				,ISNULL(CD.Name, 'Not Assigned') AS [Comorbidity]
				,ISNULL(DL.Name, 'Not Assigned') AS Districts
				,Concat_ws(' | ', ISNULL(sc.Pincode, '0'), sc.Name) AS Pincode
			FROM Student S
			INNER JOIN School sc ON S.schoolId = sc.Id
				AND sc.Isactive = 1
				AND IsNull(sc.IsDeleted, 0) = 0
			INNER JOIN Family f ON f.StudentId = S.Id
			LEFT JOIN DisabilityType dt ON S.DisabilityTypeId = dt.id
				AND IsNull(dt.IsActive, 0) = 1
				AND IsNull(dt.IsDeleted, 0) = 0
			LEFT JOIN Disabilityseverity ds ON S.SeverityTypeId = ds.id
				AND IsNull(ds.IsActive, 0) = 1
				AND IsNull(ds.IsDeleted, 0) = 0
			LEFT JOIN District_LookUp DL ON sc.DistrictId = DL.id
				AND IsNull(DL.IsActive, 0) = 1
				AND IsNull(DL.IsDeleted, 0) = 0
			LEFT JOIN (
				SELECT cc.Name
					,sc.StudentId
				FROM StudentComorbidConditions sc
				INNER JOIN ComorbidConditions cc ON cc.id = sc.ComorbidId
					AND IsNull(cc.IsActive, 0) = 1
					AND IsNull(cc.IsDeleted, 0) = 0
				) CD ON CD.StudentId = S.Id
			LEFT JOIN (
				SELECT ClassAcademicYearTermId
					,StudentId
				FROM StudentClassEnrolment
				WHERE iscurrentactive = 1
				) sce ON sce.StudentId = S.Id
			LEFT JOIN ClassAcademicYearTerm cayt ON sc.id = cayt.SchoolId
			WHERE (
					Isnull(@SchoolIds, '0') = '0'
					OR S.SchoolId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@SchoolIds, ',')
						)
					)
				AND (
					@StateId = 0
					OR sc.stateid = @StateId
					)
				AND (
					@genderId = 0
					OR s.GenderID = @genderId
					)
				AND IsNull(S.IsDeleted, 0) = 0
				AND IsNull(S.IsActive, 0) = 1
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
			)
		SELECT CASE 
				WHEN @ReportType = 'IncomeGroup'
					THEN IncomeGroup
				WHEN @ReportType = 'AgeGroup'
					THEN AgeGroup
				WHEN @ReportType = 'Gender'
					THEN Gender
				WHEN @ReportType = 'DisabilityType'
					THEN DisabilityType
				WHEN @ReportType = 'DisabilityLevel'
					THEN DisabilityLevel
				WHEN @ReportType = 'Comorbidity'
					THEN Comorbidity
				WHEN @ReportType = 'Districts'
					THEN Districts
				WHEN @ReportType = 'Pincode'
					THEN Pincode
				END [Label]
			,Count(DISTINCT StudentId) [Count]
		FROM Student_CTE
		GROUP BY CASE 
				WHEN @ReportType = 'IncomeGroup'
					THEN IncomeGroup
				WHEN @ReportType = 'AgeGroup'
					THEN AgeGroup
				WHEN @ReportType = 'Gender'
					THEN Gender
				WHEN @ReportType = 'DisabilityType'
					THEN DisabilityType
				WHEN @ReportType = 'DisabilityLevel'
					THEN DisabilityLevel
				WHEN @ReportType = 'Comorbidity'
					THEN Comorbidity
				WHEN @ReportType = 'Districts'
					THEN Districts
				WHEN @ReportType = 'Pincode'
					THEN Pincode
				END
		ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetCurrentActiveAcademicYear]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetCurrentActiveAcademicYear]
GO
Create   Procedure [dbo].[sp_GetCurrentActiveAcademicYear]
(
@SchoolId int
)
as
Begin

select ay.* From AcademicYear ay
Where ay.IsActive = 1 and ay.SchoolId = @SchoolId AND IsCurrentActive = 1
End
GO


IF object_ID(N'[dbo].[sp_GovernanceStateWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStateWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceStateWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct st.Id, sd.id as StudentId
			,isnull(st.name, 'Not Assigned') name
		FROM school sh
		INNER JOIN student sd ON sh.id = sd.schoolid
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.NiepidClassId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
			
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetComplianceDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetComplianceDocumentById]
GO
Create   Procedure [dbo].[sp_GetComplianceDocumentById]
(
	@Id int -- Document Id
)
As
Begin
	Select 
		Id,
		SchoolId,
		DocumentTypeId As DocumentId,
		Url
	From School_Compliance_Documents	
	Where Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_GovernanceStaffRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStaffRpt]
GO
Create   Procedure [dbo].[sp_GovernanceStaffRpt](	
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),	
	@StateId int = 0,	
	@SchoolIds varchar(2000) null,
	@GenderId int = 0,
	@ClassIds varchar(2000) null
)As
Begin
   If(@ReportType = 'StaffRatio')
    Begin
	 Select isnull(CAST(S.TeacherStudentRatio AS Decimal),0) AS [Count], S.Name as  [Label]  from School S 
	 inner join Student st on st.SchoolId = S.Id and IsNull(st.IsActive,0) = 1  and  IsNull(st.IsDeleted,0) = 0
	 LEFT JOIN (Select ClassAcademicYearTermId,StudentId FROM StudentClassEnrolment where iscurrentactive = 1) sce on sce.StudentId = st.Id
	 LEFT JOIN ClassAcademicYearTerm cayt on S.id = cayt.SchoolId
	 where  (Isnull(@SchoolIds,'0') = '0' OR s.Id in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ','))) 
	 and IsNull(S.IsActive,0) = 1  and  IsNull(S.IsDeleted,0) = 0
	 and (isnull(@StateId,0) = 0 or S.StateId = @StateId)
	 and (isnull(@GenderId, 0) = 0 or st.GenderId = @GenderId)
	 and (isnull(@ClassIds, '0') =  '0' OR cayt.NiepidClassId in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
	 Group by S.Name, S.TeacherStudentRatio
	 Order by [Count] desc
    End
  else
    Begin
	 Select isnull(CAST(S.TeacherStudentRatio AS Decimal),0) AS [Count], S.Name as  [Label]  from School S 
	 inner join Educator st on st.SchoolId = S.Id and IsNull(st.IsActive,0) = 1  and  IsNull(st.IsDeleted,0) = 0
	 Left join Class C on C.SchoolId = S.Id  and C.IsActive = 1 and ISNULL(c.IsDeleted, 0) = 0
	 Left join (select EducatorId,ClassId,SchoolId from (select ec.EducatorId,ct.Id as ClassID,ct.SchoolId, RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId 
					from ClassAcademicYearTerm ct 
					inner join EducatorClassEnrolment ec on ec.ClassAcademicYearTermId = ct.Id
					and IsNull(ct.IsDeleted, 0) = 0) T 
					where T.RankId = 1 )ct on ct.EducatorId = st.Id and ct.SchoolId = st.SchoolId
	 where  (Isnull(@SchoolIds,'0') = '0' OR s.Id in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ','))) 
	 and IsNull(S.IsActive,0) = 1  and  IsNull(S.IsDeleted,0) = 0
	 and (isnull(@StateId,0) = 0 or S.StateId = @StateId)
	 and (isnull(@GenderId, 0) = 0 or st.GenderId = @GenderId)
	 and (isnull(@ClassIds, '0') =  '0' Or ct.classid in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
	 Group by S.Name, S.TeacherStudentRatio
	 Order by [Count] desc
    End
End
GO


IF object_ID(N'[dbo].[sp_GetComorbidConditions]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetComorbidConditions]
GO

--exec sp_GetDisabilityTypes
Create   Procedure [dbo].[sp_GetComorbidConditions]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@SchoolId int = 1,
	@Id int = 1
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from ComorbidConditions Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GovernanceStaffRatioRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStaffRatioRpt]
GO

Create   Procedure [dbo].[sp_GovernanceStaffRatioRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

DECLARE @StudentCount TABLE(SchoolName nvarchar(1024), [Count] int)
	DECLARE @TeacherCount TABLE(SchoolName nvarchar(1024), [Count] int)


	INSERT INTO @StudentCount (SchoolName, [Count])
	SELECT name AS [label]
		,COUNT(CASE WHEN id IS NOT NULL THEN 1 ELSE NULL END) AS [Count]
	FROM (
		SELECT distinct sd.id
			,isnull(sh.name, 'Not Assigned') name
			,st.Id AS stateid
		FROM school sh
		left JOIN student sd ON sd.schoolid = sh.id 
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		inner JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--left JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0 and ay.Name = '2024-2025'
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id	
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0 
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC



	INSERT INTO @TeacherCount  (SchoolName, [Count])
	SELECT name AS [label]
		,COUNT(CASE WHEN id IS NOT NULL THEN 1 ELSE NULL END) AS [Count]
	FROM (
		SELECT distinct e.id
			,isnull(sh.name, 'Not Assigned') name
			,st.Id AS stateid
		FROM school sh
		left JOIN Educator e ON e.schoolid = sh.id 
			AND e.isactive = 1
			AND e.isdeleted = 0
		inner JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--left JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0 and ay.Name = '2024-2025'
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,EducatorId
		--	FROM EducatorClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) ece ON ece.EducatorId = e.Id	
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = ece.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0 
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR e.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC


	Select sc.SchoolName as [label],  cast(round(CAST(sc.[Count] AS DECIMAL(4,2)) / CAST(tc.[Count] AS DECIMAL(4,2)),2) AS DECIMAL(4,2)) AS [Count] FROM @StudentCount sc
		JOIN @TeacherCount tc on sc.SchoolName = tc.SchoolName




	--SELECT Name AS [label]
	--	,count(isnull(Id, 0)) AS [Count]
	--FROM (
	--	SELECT isnull(CAST(s.TeacherStudentRatio AS DECIMAL), 0) AS Id
	--		,s.Name
	--	FROM School s
	--	INNER JOIN Student st ON st.SchoolId = s.Id
	--		AND IsNull(st.IsActive, 0) = 1
	--		AND IsNull(st.IsDeleted, 0) = 0
	--	INNER JOIN AcademicYear ay ON ay.SchoolId = s.Id 
	--	    AND ay.IsActive = 1 
	--		AND ay.IsDeleted = 0
	--	LEFT JOIN (
	--		SELECT ClassAcademicYearTermId
	--			,StudentId
	--		FROM StudentClassEnrolment
	--		WHERE iscurrentactive = 1
	--		) sce ON sce.StudentId = st.Id
	--	LEFT JOIN ClassAcademicYearTerm cayt ON cayt.SchoolId = s.id 
	--	WHERE (
	--			Isnull(@SchoolIds, '0') = '0'
	--			OR s.Id IN (
	--				SELECT cast(value AS INT)
	--				FROM STRING_SPLIT(@SchoolIds, ',')
	--				)
	--			)
	--		AND s.IsActive = 1
	--		AND s.IsDeleted = 0
	--		AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
	--		AND (
	--			isnull(@StateId, 0) = 0
	--			OR S.StateId = @StateId
	--			)
	--		AND (
	--			isnull(@GenderId, 0) = 0
	--			OR st.GenderId = @GenderId
	--			)
	--		AND (
	--			isnull(@ClassIds, '0') = '0'
	--			OR cayt.NiepidClassId IN (
	--				SELECT cast(value AS INT)
	--				FROM STRING_SPLIT(@ClassIds, ',')
	--				)
	--			)
	--	) cd
	--GROUP BY Name
	--ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetComorbidConditionById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetComorbidConditionById]
GO
Create   Procedure [dbo].[sp_GetComorbidConditionById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        ComorbidConditions
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_GovernanceStaffGenderRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStaffGenderRpt]
GO


Create   Procedure [dbo].[sp_GovernanceStaffGenderRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT DISTINCT E.Id
			,CASE 
				WHEN E.GenderId = 1
					THEN 'Male'
				WHEN E.GenderId = 2
					THEN 'Female'
				ELSE 'Transgender'
				END AS Name
		FROM Educator E
		LEFT JOIN school sh ON sh.Id = E.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0

		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--INNER JOIN ClassAcademicYearTerm cay ON cay.SchoolId = sh.id
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR E.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isNull(@GenderId, 0) = 0
				OR E.GenderId = @GenderId
				)
			AND E.IsActive = 1
			AND IsNull(E.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.NiepidClassId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClassesForTermChange]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClassesForTermChange]
GO
Create   Procedure [dbo].[sp_GetClassesForTermChange]
(
@SchoolId int,
@AcademicYearId int = NULL
)
as

Begin

DECLARE @AllClassTerm TABLE(Id int, ClassName nvarchar(512), TermId int, AcademicYearId int, SchoolId int, RankId int)

IF(ISNULL(@AcademicYearId,0) = 0)
BEGIN
 SELECT @AcademicYearId = Id FROM AcademicYear Where SchoolId = @SchoolId AND IsCurrentActive = 1
END


INSERT INTO @AllClassTerm
select cayt.Id
	  ,cayt.[Name] AS 'ClassName'
      ,cayt.[TermId]
      ,cayt.[AcademicYearId]
      ,cayt.[SchoolId]
	  ,RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId
from ClassAcademicYearTerm cayt
where cayt.SchoolId = @SchoolId AND cayt.AcademicYearId = @AcademicYearId AND IsNull(cayt.IsDeleted, 0) = 0 


	Select act1.ClassName,
			act1.Id AS 'CurrentClassAcademicYearTermId', act1.TermId AS 'CurrentTermId', t1.Name AS 'CurrentTermName',
			act2.Id AS 'NextClassAcademicYearTermId', act2.TermId AS 'NextTermId', t2.Name AS 'NextTermName'

	
		FROM @AllClassTerm act1
		JOIN @AllClassTerm act2 on act1.ClassName = act2.ClassName AND act2.RankId > 1
		JOIN Term t1 ON t1.Id = act1.TermId
		JOIN Term t2 ON t2.Id = act2.TermId
		WHERE act1.RankId = 1
		


End
GO


IF object_ID(N'[dbo].[sp_GovernanceStaffExperiRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStaffExperiRpt]
GO
Create   Procedure [dbo].[sp_GovernanceStaffExperiRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
		, SortOrder = case when Name is null then 5
                        when Name = 'Fresher' then 1
						when Name = '2 to 4 years' then 2
						when Name = '5 to 10 years' then 3
						when Name = '10 years and above' then 4
                        else 6
                    end
	FROM (
		SELECT DISTINCT E.Id
			,CASE 
				WHEN IsNull(E.Experience, 0) < 2
					THEN 'Fresher'
				WHEN IsNull(E.Experience, 0) BETWEEN 2
						AND 4
					THEN '2 to 4 years'
				WHEN IsNull(E.Experience, 0) BETWEEN 5
						AND 10
					THEN '5 to 10 years'
				ELSE '10 years and above'
				END AS Name
		FROM Educator E
		LEFT JOIN school sh ON sh.Id = E.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--INNER JOIN ClassAcademicYearTerm cay ON cay.SchoolId = sh.id
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR E.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isNull(@GenderId, 0) = 0
				OR E.GenderId = @GenderId
				)
			AND E.IsActive = 1
			AND IsNull(E.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.NiepidClassId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY name
	ORDER BY SortOrder
	--ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClasses]
GO
--exec sp_GetClasses null,null,null,null,null
Create   Procedure [dbo].[sp_GetClasses]
(
@Filter varchar(100) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@Status bit = true
)
as
Begin
SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' + @Filter + '%'
End
 IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    select COUNT(*) OVER() AS TotalRecords,
	c.Id, s.Name SchoolName, c.ClassName, c.StudentCount, c.BoysCount, c.GirlsCount, c.TeacherCount, c.TeacherStudentRatio ,c.IsActive 
    from Class c
    join School s on s.Id = c.SchoolId
    Where 
	IsNull(c.IsDeleted, 0) = 0 AND
	IsNull(s.IsActive, 1) = @Status AND
	s.IsActive = 1 and (@condition = '%%' OR c.ClassName Like  @condition OR 
          c.ClassName Like @condition )
    ORDER BY 
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN c.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN c.Id END desc,
	CASE WHEN @SortBy = 'ClassName' and @SortDirection = 'asc' THEN c.ClassName END,
	CASE WHEN @SortBy = 'ClassName' and @SortDirection = 'desc' THEN c.ClassName END desc,
	CASE WHEN @SortBy = 'SchoolName' and @SortDirection = 'asc' THEN s.Name END,
	CASE WHEN @SortBy = 'SchoolName' and @SortDirection = 'desc' THEN s.Name END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN c.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN c.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN c.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN c.CreatedDate END desc
    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GovernanceStaffEduRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceStaffEduRpt]
GO

Create   Procedure [dbo].[sp_GovernanceStaffEduRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(Id, 0)) AS [Count]
	FROM (
		SELECT DISTINCT e.Id AS Id
			,q.[Name]
		FROM Educator e
		LEFT JOIN school sh ON sh.Id = e.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0
		LEFT JOIN Qualification_LookUp q ON q.Id = e.Qualification
		
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0
		
		--INNER JOIN ClassAcademicYearTerm cay ON cay.SchoolId = sh.id
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id
		--	AND ay.IsActive = 1
		--	AND ay.IsDeleted = 0
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR e.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isNull(@GenderId, 0) = 0
				OR e.GenderId = @GenderId
				)
			AND e.IsActive = 1
			AND IsNull(e.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.NiepidClassId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY Name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClassById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClassById]
GO
Create   Procedure [dbo].[sp_GetClassById]
(
@Id int
)
as
Begin

select c.* From Class c
Where c.IsActive = 1 and c.Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_GovernanceSchoolWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceSchoolWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceSchoolWiseRpt] 
    (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT name AS [label]
		,COUNT(CASE WHEN id IS NOT NULL THEN 1 ELSE NULL END) AS [Count]
	FROM (
		SELECT distinct sd.id
			,isnull(sh.name, 'Not Assigned') name
			,st.Id AS stateid
		FROM school sh
		left JOIN student sd ON sd.schoolid = sh.id 
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		inner JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--left JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0 and ay.Name = '2024-2025'
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id	
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0 
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClassAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClassAuditLog]
GO
Create   Procedure [dbo].[sp_GetClassAuditLog]
(
	@Id int NULL
)
As
Begin
    Select  	   
        c.ClassId,		
	    c.ClassName,
		s.Name As SchoolName,
		c.StudentCount,
		c.BoysCount,
		c.GirlsCount,
		c.TeacherCount,
		c.TeacherStudentRatio,
		c.IsActive,
		au.FirstName+' '+au.LastName As UpdatedBy,
		c.UpdatedDate,
		c.Activity,
		c.Id,
		c.ParentId
	From ClassHistory c
		Join School s On c.SchoolId = s.Id	
		Left Join AspNetUsers au on c.UpdatedBy = au.Id
	Where IsNull(@Id,0) = 0 Or c.SchoolId = @Id
	Order By c.ClassId Asc, isnull(c.ParentId,0) Asc

End
GO


IF object_ID(N'[dbo].[sp_GovernanceSchoolRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceSchoolRpt]
GO

Create   Procedure [dbo].[sp_GovernanceSchoolRpt] (
	@ReportType NVARCHAR(25)
	,@SchoolId INT = 0
	,@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(2000) NULL
	)
AS
BEGIN
	WITH Student_CTE (
		StudentId
		,StudentName
		,IncomeGroup
		,AgeGroup
		,Gender
		,DisabilityType
		,DisabilityLevel
		,Comorbidity
		,Districts
		,Pincode
		)
	AS (
		SELECT S.Id AS StudentId
			,(IsNull(S.FirstName, '') + ' ' + IsNull(S.LastName, '')) AS StudentName
			,IsNull((
					SELECT IL.Description
					FROM IncomeType_LookUp IL
					WHERE IL.Id = (
							SELECT IsNull(max(IncomeTypeId), 0)
							FROM Family F
							WHERE F.StudentId = S.Id
								AND F.IsActive = 1
								AND IsNull(F.IsDeleted, 0) = 0
							)
					), 'Not Assigned') AS IncomeGroup
			,CASE 
				WHEN (datediff(year, S.DOB, getdate()) < 11)
					THEN '05 to 10'
				WHEN (datediff(year, S.DOB, getdate()) < 16)
					THEN '10 to 15'
				ELSE '15 And Above'
				END AS AgeGroup
			,CASE 
				WHEN S.GenderId = 1
					THEN 'Male'
				WHEN S.GenderId = 2
					THEN 'Female'
				ELSE 'Transgender'
				END AS Gender
			,IsNull(dt.Name, 'Not Assigned') AS [DisabilityType]
			,IsNull(ds.Name, 'Not Assigned') AS [DisabilityLevel]
			,ISNULL(CD.Name, 'Not Assigned') AS [Comorbidity]
			,ISNULL(DL.Name, 'Not Assigned') AS Districts
			,Concat_ws(' | ', ISNULL(sc.Pincode, '0'), sc.Name) AS Pincode
		FROM Student S
		INNER JOIN School sc ON S.schoolId = sc.Id
			AND sc.Isactive = 1
			AND IsNull(sc.IsDeleted, 0) = 0
		INNER JOIN Family f ON f.StudentId = S.Id
		LEFT JOIN DisabilityType dt ON S.DisabilityTypeId = dt.id
			AND IsNull(dt.IsActive, 0) = 1
			AND IsNull(dt.IsDeleted, 0) = 0
		LEFT JOIN Disabilityseverity ds ON S.SeverityTypeId = ds.id
			AND IsNull(ds.IsActive, 0) = 1
			AND IsNull(ds.IsDeleted, 0) = 0
		LEFT JOIN District_LookUp DL ON sc.DistrictId = DL.id
			AND IsNull(DL.IsActive, 0) = 1
			AND IsNull(DL.IsDeleted, 0) = 0
		LEFT JOIN (
			SELECT cc.Name
				,sc.StudentId
			FROM StudentComorbidConditions sc
			INNER JOIN ComorbidConditions cc ON cc.id = sc.ComorbidId
				AND IsNull(cc.IsActive, 0) = 1
				AND IsNull(cc.IsDeleted, 0) = 0
			) CD ON CD.StudentId = S.Id
		LEFT JOIN (
			SELECT cayt.id
				,se.studentid
				,cayt.schoolid
			FROM StudentClassEnrolment se
			INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
				AND cayt.isActive = 1
			) stp ON stp.schoolid = sc.id
			AND stp.studentid = s.Id
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR S.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (
				@StateId = 0
				OR sc.stateid = @StateId
				)
			AND (
				@genderId = 0
				OR s.GenderID = @genderId
				)
			AND IsNull(S.IsDeleted, 0) = 0
			AND IsNull(S.IsActive, 0) = 1
			AND (
				isnull(@ClassIds, '0') = '0'
				OR stp.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		)
	SELECT CASE 
			WHEN @ReportType = 'IncomeGroup'
				THEN IncomeGroup
			WHEN @ReportType = 'AgeGroup'
				THEN AgeGroup
			WHEN @ReportType = 'Gender'
				THEN Gender
			WHEN @ReportType = 'DisabilityType'
				THEN DisabilityType
			WHEN @ReportType = 'DisabilityLevel'
				THEN DisabilityLevel
			WHEN @ReportType = 'Comorbidity'
				THEN Comorbidity
			WHEN @ReportType = 'Districts'
				THEN Districts
			WHEN @ReportType = 'Pincode'
				THEN Pincode
			END [Label]
		,Count(DISTINCT StudentId) [Count]
	FROM Student_CTE
	GROUP BY CASE 
			WHEN @ReportType = 'IncomeGroup'
				THEN IncomeGroup
			WHEN @ReportType = 'AgeGroup'
				THEN AgeGroup
			WHEN @ReportType = 'Gender'
				THEN Gender
			WHEN @ReportType = 'DisabilityType'
				THEN DisabilityType
			WHEN @ReportType = 'DisabilityLevel'
				THEN DisabilityLevel
			WHEN @ReportType = 'Comorbidity'
				THEN Comorbidity
			WHEN @ReportType = 'Districts'
				THEN Districts
			WHEN @ReportType = 'Pincode'
				THEN Pincode
			END
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClassAcademicYearTermById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClassAcademicYearTermById]
GO
create   proc [dbo].[sp_GetClassAcademicYearTermById](@Id INT)
AS
BEGIN
	SELECT * from ClassAcademicYearTerm where Id = @Id AND ISNULL(IsDeleted, 0) = 0
END
GO


IF object_ID(N'[dbo].[sp_GovernanceIncomeWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceIncomeWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceIncomeWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT  name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.id
			,IsNull((
						SELECT IL.Description
						FROM IncomeType_LookUp IL
						WHERE IL.Id = (
								SELECT Max(IncomeTypeId)
								FROM Family F JOIN Family_Student_Mapping fsm on F.Id = fsm.FamilyId and fsm.StudentId = sd.Id
								WHERE --F.StudentId = sd.Id
									 F.IsActive = 1 and F.EmergencyContact = 0
									AND IsNull(F.IsDeleted, 0) = 0
									AND IL.IsActive = 1
								--SELECT Max(IncomeTypeId)
								--FROM Family F
								--WHERE F.StudentId = sd.Id
								--	AND F.IsActive = 1
								--	AND IsNull(F.IsDeleted, 0) = 0
								--	AND IL.IsActive = 1
								)
						), 'Not Assigned') AS Name
			,st.Id AS stateid
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0	

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetClassAcademicYearTermAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetClassAcademicYearTermAuditLog]
GO
Create   Procedure [dbo].[sp_GetClassAcademicYearTermAuditLog]
(
    @Id int NULL
)
AS
BEGIN
    SELECT
        cayth.Id,
        cayth.ParentId,
        cayth.ClassAcademicYearTermId,
        cayth.Name AS ClassAcademicYearTermName,
        cayth.NiepidClassId,
        nc.Name AS NiepidClassName,
        cayth.TermId,
        t.Name AS TermName,
        cayth.AcademicYearId,
        ay.Name AS AcademicYearName,
        cayth.SchoolId,
        s.Name AS SchoolName,
        cayth.IsActive,
        cayth.CreatedBy,
        cayth.CreatedDate,
        au1.FirstName + ' ' + au1.LastName AS CreatedByName,
        cayth.UpdatedBy,
        cayth.UpdatedDate,
        au2.FirstName + ' ' + au2.LastName AS UpdatedByName,
        cayth.IsDeleted,
        cayth.Activity,
        cayth.HistoryCreatedDate,
        cayth.HistoryUpdatedBy
    FROM ClassAcademicYearTermHistory cayth
    JOIN School s ON cayth.SchoolId = s.Id
    JOIN AcademicYear ay ON cayth.AcademicYearId = ay.Id
    JOIN Term t ON cayth.TermId = t.Id
    JOIN NiepidClass nc ON cayth.NiepidClassId = nc.Id
    LEFT JOIN AspNetUsers au1 ON cayth.CreatedBy = au1.Id
    LEFT JOIN AspNetUsers au2 ON cayth.UpdatedBy = au2.Id
    WHERE ISNULL(@Id, 0) = 0 OR cayth.ClassAcademicYearTermId = @Id
    ORDER BY cayth.Id DESC;
END
GO


IF object_ID(N'[dbo].[sp_GovernanceGenderWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceGenderWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceGenderWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,CASE 
				WHEN sd.GenderId = 1
					THEN 'Male'
				WHEN sd.GenderId = 2
					THEN 'Female'
				ELSE 'Transgender'
				END AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetCityById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetCityById]
GO


-- Create Stored Procedure for Getting City by Id
Create   Procedure [dbo].[sp_GetCityById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        City_LookUp
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_GovernanceDistrictWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceDistrictWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceDistrictWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(dl.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0

		LEFT JOIN District_LookUp dl ON dl.id = sh.DistrictId 
			AND dl.IsActive = 1 
			AND dl.IsDeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetCities]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetCities]
GO


-- Create Stored Procedure for Retrieving Cities with State, District, and Taluk Names
Create   Procedure [dbo].[sp_GetCities]
(
    @Filter varchar(512) = NULL,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'desc',
    @Status bit = TRUE,
    @StateId int = NULL,
    @DistrictId int = NULL,
    @TalukaId int = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
    IF (@Filter IS NULL)
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    SELECT COUNT(*) OVER() AS TotalRecords,
            c.Id,
            c.Name,
            c.StateId,
            s.Name AS StateName,
            c.DistrictId,
            d.Name AS DistrictName,
            c.TalukaId,
            t.Name AS TalukName,
            c.IsActive,
            c.CreatedBy,
            c.CreatedDate,
            c.UpdatedBy,
            c.UpdatedDate,
            c.IsDeleted
    FROM City_LookUp c
    LEFT JOIN State_LookUp s ON c.StateId = s.Id
    LEFT JOIN District_LookUp d ON c.DistrictId = d.Id
    LEFT JOIN Taluk_LookUp t ON c.TalukaId = t.Id
    WHERE IsNull(c.IsDeleted, 0) = 0 
            AND IsNull(c.IsActive, 1) = @Status 
            AND (COALESCE(@StateId, c.StateId) = c.StateId)
            AND (COALESCE(@DistrictId, c.DistrictId) = c.DistrictId)
            AND (COALESCE(@TalukaId, c.TalukaId) = c.TalukaId)
            AND (@Filter IS NULL OR LOWER(c.Name) LIKE LOWER(@condition))

    ORDER BY
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN c.Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN c.Id END DESC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'asc' THEN c.Name END ASC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'desc' THEN c.Name END DESC,
        CASE WHEN @SortBy = 'StateName' AND @SortDirection = 'asc' THEN s.Name END ASC,
        CASE WHEN @SortBy = 'StateName' AND @SortDirection = 'desc' THEN s.Name END DESC,
        CASE WHEN @SortBy = 'DistrictName' AND @SortDirection = 'asc' THEN d.Name END ASC,
        CASE WHEN @SortBy = 'DistrictName' AND @SortDirection = 'desc' THEN d.Name END DESC,
        CASE WHEN @SortBy = 'TalukName' AND @SortDirection = 'asc' THEN t.Name END ASC,
        CASE WHEN @SortBy = 'TalukName' AND @SortDirection = 'desc' THEN t.Name END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN c.IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN c.IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN c.CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN c.CreatedDate END DESC

    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_GovernanceAgeWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GovernanceAgeWiseRpt]
GO

Create   Procedure [dbo].[sp_GovernanceAgeWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,CASE 
				WHEN (datediff(year, sd.DOB, getdate()) < 11)
					THEN '05 to 10'
				WHEN (datediff(year, sd.DOB, getdate()) < 16)
					THEN '10 to 15'
				ELSE '15 And Above'
				END AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0


		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY name
	--ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetChildMonitoring]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetChildMonitoring]
GO

Create   Procedure [dbo].[sp_GetChildMonitoring]
(
@StudentId int = NULL,
@FilterType nvarchar(50) = NULL,
@Filter nvarchar(512) = NULL,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@SchoolId int = 0,
@ClassId int = 0,
@CurrentUserId int = 0
)

as

Begin
   DECLARE @condition varchar(1000)
   DECLARE @currentUserEmail varchar(1000)
   DECLARE @classIds TABLE(Id int)
Declare @StudentMonitoring Table
(
Id int,
FirstName nvarchar(256),
LastName nvarchar(256),
ClassId int,
ClassName nvarchar(512),
SchoolId int,
SchoolName nvarchar(512),
CreatedDate datetime,
IsActive bit,
GenderId int,
EducatorId int, 
EducatorNme nvarchar(512),
NumberOfStudentSessions int,
NumberOfParentSessions int,
Goals nvarchar(max),
Observation nvarchar(max),
Outcome nvarchar(max),
TherapyName nvarchar(512),
LongTermGoal nvarchar(512),
LongTermDesc nvarchar(max),
ShortTermGoal nvarchar(512),
ExternalUrl nvarchar(512),
FlashCardUrl nvarchar(512),
ShortTermDesc  nvarchar(max),
IsAboveFourteenArea bit,
IsFreeze bit
)
 
  IF @Filter IS NULL
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + trim(@Filter) + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	--Check if user is teacher then apply class filter assigned to the teacher
	IF (ISNULL(@CurrentUserId, 0) != 0 AND EXISTS(SELECT 1 FROM UserRoles Where UserId = @CurrentUserId AND RoleId = 3))
	BEGIN
		SELECT @currentUserEmail = Email From AspNetUsers Where Id = @CurrentUserId
		--Insert INTO @classIds Select ClassId FROM Class_Teacher_Mapping ctm 
		--		JOIN Educator e on ctm.TeacherId = e.Id 
		--		JOIN Class c on ctm.ClassId = c.Id
		--				Where e.Email = @currentUserEmail 
		--				AND c.IsActive = 1 and ISNULL(c.IsDeleted,0) = 0

		Insert INTO @classIds Select ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
				JOIN Educator e on ece.EducatorId = e.Id 
				JOIN ClassAcademicYearTerm cayt on ece.ClassAcademicYearTermId = cayt.Id
						Where e.Email = @currentUserEmail 
						AND cayt.IsActive = 1 and ISNULL(cayt.IsDeleted,0) = 0
	END

	PRINT @currentUserEmail

if (@StudentId is NULL)
Begin

Insert into @StudentMonitoring(
Id,
FirstName,
LastName,
ClassId,
ClassName,
SchoolId,
SchoolName,
CreatedDate,
IsActive,
GenderId,
EducatorId, 
EducatorNme,
NumberOfStudentSessions,
NumberOfParentSessions,
Goals,
Observation,
Outcome,
TherapyName,
LongTermGoal,
LongTermDesc,
ShortTermGoal,
ExternalUrl,
FlashCardUrl,
ShortTermDesc,
IsAboveFourteenArea
)
Select s.Id,s.FirstName,s.LastName,
--s.ClassId,c.ClassName,
cayt.Id AS 'ClassAcademicYearTermId', cayt.Name AS 'ClassName',
sc.Id as SchoolId, sc.Name as SchoolName,s.CreatedDate,s.IsActive,s.GenderId,
e.Id EducatorId, e.Name as EducatorNme,0,0,'','','','','','','','','','',0 from 
Student s
--join Class c on c.Id = s.ClassId
join School sc on sc.Id = s.SchoolId
left join Educator e on e.Id = s.EducatorId 
left join StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
left join ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
Where IsNULL(s.IsActive,1) = 1 AND IsNULL(s.IsDeleted,0) = 0
AND (IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) 
AND (IsNULL(@ClassId, 0) = 0 OR s.ClassId = @ClassId)
AND (IsNULL(@currentUserEmail, '') = '' OR sce.ClassAcademicYearTermId IN (Select Id from @classIds))
End
Else
Begin

select distinct b.StudentId,bc.Id CheckListId into #tempbase from Student_BA_Assessment b
left join BA_CheckList bc on bc.Id = b.CheckListId

if(@FilterType = 'BaseLine')
Begin

	Insert into @StudentMonitoring(
	Id,
	FirstName,
	LastName,
	ClassId,
	ClassName,
	SchoolId,
	SchoolName,
	CreatedDate,
	IsActive,
	GenderId,
	EducatorId, 
	EducatorNme,
	NumberOfStudentSessions,
	NumberOfParentSessions,
	Goals,
	Observation,
	Outcome,
	TherapyName,
	LongTermGoal,
	LongTermDesc,
	ShortTermGoal,
	ExternalUrl,
	FlashCardUrl,
	ShortTermDesc,
	IsAboveFourteenArea
	)
	Select s.Id,s.FirstName,s.LastName,
	--s.ClassId,c.ClassName,
	cayt.Id AS 'ClassAcademicYearTermId',
	cayt.Name AS 'ClassName',
	sc.Id as SchoolId, sc.Name as SchoolName,s.CreatedDate,s.IsActive,s.GenderId,
	e.Id EducatorId, e.Name as EducatorNme,0,0,'','','','','','','','','','',bc.IsAboveFourteenArea
	from Student s
	--join Class c on c.Id = s.ClassId
    join School sc on sc.Id = s.SchoolId
    left join Educator e on e.Id = s.EducatorId 
	left join StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
	left join ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
	inner join #tempbase b on b.StudentId = s.Id
	inner join BA_CheckList bc on bc.Id = b.CheckListId
	Where s.Id = @StudentId AND IsNULL(s.IsActive,1) = 1 AND IsNULL(s.IsDeleted,0) = 0
	AND (IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) 
	AND (IsNULL(@ClassId, 0) = 0 OR s.ClassId = @ClassId)
	AND (IsNULL(@currentUserEmail, '') = '' OR s.ClassId IN (Select Id from @classIds))
End

if(@FilterType = 'Therapies')
Begin

	Insert into @StudentMonitoring(
	Id,
	FirstName,
	LastName,
	ClassId,
	ClassName,
	SchoolId,
	SchoolName,
	CreatedDate,
	IsActive,
	GenderId,
	EducatorId, 
	EducatorNme,
	NumberOfStudentSessions,
	NumberOfParentSessions,
	Goals,
	Observation,
	Outcome,
	TherapyName,
	LongTermGoal,
	LongTermDesc,
	ShortTermGoal,
	ExternalUrl,
	FlashCardUrl,
	ShortTermDesc,
	IsAboveFourteenArea
	)
	Select s.Id,s.FirstName,s.LastName,s.ClassId,c.ClassName,
	sc.Id as SchoolId, sc.Name as SchoolName,s.CreatedDate,s.IsActive,s.GenderId,
	e.Id EducatorId, e.Name as EducatorNme,
    t.NumberOfStudentSessions,t.NumberOfParentSessions,t.Goal,t.Observation,t.Outcome,
	--t.TherapyId, 
	l.TherapyName ,'','','','','','',0
    from Student s
	join Class c on c.Id = s.ClassId
	join School sc on sc.Id = s.SchoolId
	left join Educator e on e.Id = s.EducatorId 
	join StudentTherapy t on s.Id = t.StudentId
	join Therapy_Lookup l on t.TherapyId = l.Id 
	Where  s.Id = @StudentId AND IsNULL(s.IsActive,1) = 1 AND IsNULL(s.IsDeleted,0) = 0 AND IsNULL(t.IsActive,1) = 1 AND  IsNULL(t.IsDeleted,0) = 0
	AND (IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) 
	AND (IsNULL(@ClassId, 0) = 0 OR s.ClassId = @ClassId) 
	AND (IsNULL(@currentUserEmail, '') = '' OR s.ClassId IN (Select Id from @classIds))
End

if(@FilterType = 'Goals')
Begin

Insert into @StudentMonitoring(
	Id,
	FirstName,
	LastName,
	ClassId,
	ClassName,
	SchoolId,
	SchoolName,
	CreatedDate,
	IsActive,
	GenderId,
	EducatorId, 
	EducatorNme,
	NumberOfStudentSessions,
	NumberOfParentSessions,
	Goals,
	Observation,
	Outcome,
	TherapyName,
	LongTermGoal,
	LongTermDesc,
	ShortTermGoal,
	ExternalUrl,
	FlashCardUrl,
	ShortTermDesc,
	IsAboveFourteenArea
	)
	Select s.Id,s.FirstName,s.LastName,s.ClassId,c.ClassName,
	sc.Id as SchoolId, sc.Name as SchoolName,s.CreatedDate,s.IsActive,s.GenderId,
	e.Id EducatorId, e.Name as EducatorNme,
	0,0,'','','','',
	ltg.Name LongTermGoal,ltg.Description LongTermDesc, 
	stg.Name ShortTermGoal,stg.ExternalUrl,stg.FlashCardUrl,stg.Description ShortTermDesc,bc.IsAboveFourteenArea
	from Student s

	join Class c on c.Id = s.ClassId
	join School sc on sc.Id = s.SchoolId
	left join Educator e on e.Id = s.EducatorId 
	join Student_BA_AssessMent b on s.Id = b.StudentId
	join BA_CheckList bc on bc.Id = b.CheckListId
	join Area a on b.AreaId = a.Id
	join SubArea sa on b.SubAreaId = sa.Id
	join LongTermGoal_Area_Mapping lam on b.AreaId = lam.AreaId
	join LongTermGoal ltg on lam.LongTermGoalId = ltg.Id
	join ShortTermGoal stg on ltg.Id = stg.LongTermGoalId 
	Where  s.Id = @StudentId AND IsNULL(s.IsActive,1) = 1 AND IsNULL(s.IsDeleted,0) = 0
	AND (IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) 
	AND (IsNULL(@ClassId, 0) = 0 OR s.ClassId = @ClassId) 
	AND (IsNULL(@currentUserEmail, '') = '' OR s.ClassId IN (Select Id from @classIds))
End

End

UPDATE sm
SET sm.IsFreeze = sb.IsFreeze
FROM @StudentMonitoring sm
JOIN StudentBaseLine sb
ON sm.Id = sb.StudentId
WHERE sb.IsDeleted = 0 AND sb.IsActive = 1
AND (@condition = '%%' OR
        sm.FirstName LIKE @condition OR
        sm.LastName LIKE @condition OR
        REPLACE(CONCAT(sm.FirstName, sm.LastName), ' ', '') LIKE REPLACE(@condition, ' ', '') OR
        sm.ClassName LIKE @condition OR
        sm.SchoolName LIKE @condition
    )
AND (ISNULL(@SchoolId, 0) = 0 OR sm.SchoolId = @SchoolId)


 Select COUNT(*) OVER() AS TotalRecords, * from @StudentMonitoring s
 Where 
    (@condition = '%%' OR
        s.FirstName LIKE @condition OR
        s.LastName LIKE @condition OR
		Replace(CONCAT(s.FirstName, s.LastName),' ','') Like Replace(@condition,' ','') OR
        --s.ClassId LIKE @condition OR
		s.ClassName LIKE @condition OR
        --s.EducatorId LIKE @condition 
		s.SchoolName LIKE @condition 
		--OR s.EducatorNme LIKE @condition
		)
		AND (IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) 
    ORDER BY 

        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN s.Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN s.Id END DESC,
		  CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'asc' THEN s.FirstName END ASC,
        CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'desc' THEN s.FirstName END DESC,
		  CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'asc' THEN s.LastName END ASC,
        CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'desc' THEN s.LastName END DESC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'asc' THEN s.SchoolId END ASC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'desc' THEN s.SchoolId END DESC,
		CASE WHEN @SortBy = 'SchoolName' AND @SortDirection = 'asc' THEN s.SchoolName END ASC,
        CASE WHEN @SortBy = 'SchoolName' AND @SortDirection = 'desc' THEN s.SchoolName END DESC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'asc' THEN s.GenderId END ASC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'desc' THEN s.GenderId END DESC,
        CASE WHEN @SortBy = 'ClassId' AND @SortDirection = 'asc' THEN s.ClassId END ASC,
        CASE WHEN @SortBy = 'ClassId' AND @SortDirection = 'desc' THEN s.ClassId END DESC,
		CASE WHEN @SortBy = 'ClassName' AND @SortDirection = 'asc' THEN s.ClassName END ASC,
        CASE WHEN @SortBy = 'ClassName' AND @SortDirection = 'desc' THEN s.ClassName END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN s.IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN s.IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN s.CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN s.CreatedDate END DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GoverDisabilityTypRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GoverDisabilityTypRpt]
GO

Create   Procedure [dbo].[sp_GoverDisabilityTypRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(dt.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN DisabilityType dt ON dt.id = sd.DisabilityTypeId
			AND dt.IsActive = 1
			AND dt.IsDeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetCertifications]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetCertifications]
GO
Create   Procedure [dbo].[sp_GetCertifications]
(
@Id int 
)
as

Begin
Select * from School_Certifications where SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_GoverDisabilityLvlRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GoverDisabilityLvlRpt]
GO

Create   Procedure [dbo].[sp_GoverDisabilityLvlRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
		, SortOrder = case when Name is null then 5
                        when Name = 'Mild' then 1
						when Name = 'Moderate' then 2
						when Name = 'Severe' then 3
						when Name = 'Not Assigned' then 4
                        else 6
                    end
	FROM (
		SELECT distinct sd.Id
			,IsNull(ds.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN Disabilityseverity ds on ds.id  = sd.SeverityTypeId
		    AND ds.IsActive = 1 
			AND ds.IsDeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId 
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY SortOrder
	--ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_GetBASubAreaList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetBASubAreaList]
GO
Create   Procedure [dbo].[sp_GetBASubAreaList]
	@IsAboveFourteenArea bit
AS
BEGIN
	SELECT
		bsa.Id,
		bsa.AreaId,
		bsa.Name,
		a.Name AS AreaName,
		bsa.DisplayOrder,
		bsa.IsAboveFourteenArea,
		bsa.IsActive,
		bsa.IsDeleted
	FROM BA_SubArea bsa
	JOIN BA_Area a
		ON a.Id = bsa.AreaId
	WHERE bsa.IsActive = 1 AND bsa.IsDeleted = 0 AND bsa.IsAboveFourteenArea = @IsAboveFourteenArea
	ORDER BY bsa.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GoverDisabilityComorbidityRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GoverDisabilityComorbidityRpt]
GO

Create   Procedure [dbo].[sp_GoverDisabilityComorbidityRpt]
    @AcademicYear NVARCHAR(25),
    @StateId INT = 0,
    @SchoolIds VARCHAR(2000) = '0',
    @GenderId INT = 0,
    @ClassIds VARCHAR(3000) = '0'
AS
BEGIN
    SELECT 
        dis.Name AS [Disability],
        ISNULL(SUM(CASE WHEN com.Name = 'Epilepsy' THEN 1 ELSE 0 END), 0) AS [Epilepsy],
        ISNULL(SUM(CASE WHEN com.Name = 'Not Assigned' THEN 1 ELSE 0 END), 0) AS [NotAssigned],
        ISNULL(SUM(CASE WHEN com.Name = 'Learning Disabilities' THEN 1 ELSE 0 END), 0) AS [LearningDisabilities],
        ISNULL(SUM(CASE WHEN com.Name = 'Locomotor Disabilities' THEN 1 ELSE 0 END), 0) AS [LocomotorDisability],
        ISNULL(SUM(CASE WHEN com.Name = 'ADHD' THEN 1 ELSE 0 END), 0) AS [ADHD]
    FROM (
        -- Disability Data
        SELECT distinct
            sd.Id AS StudentId,
            ISNULL(dt.Name, 'Not Assigned') AS Name
        FROM 
            school sh
        INNER JOIN 
            student sd ON sd.schoolid = sh.id
            AND sd.isactive = 1
            AND sd.isdeleted = 0
        INNER JOIN 
            state_lookup st ON st.id = sh.stateid
            AND st.isactive = 1
            AND st.isdeleted = 0
        --INNER JOIN 
        --    AcademicYear ay ON ay.SchoolId = sh.Id 
        --    AND ay.IsActive = 1 
        --    AND ay.IsDeleted = 0
        LEFT JOIN 
            DisabilityType dt ON dt.id = sd.DisabilityTypeId
            AND dt.IsActive = 1
            AND dt.IsDeleted = 0
        
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--LEFT JOIN (
        --    SELECT 
        --        ClassAcademicYearTermId,
        --        StudentId
        --    FROM 
        --        StudentClassEnrolment
        --    WHERE 
        --        iscurrentactive = 1
        --) sce ON sce.StudentId = sd.Id
        --LEFT JOIN 
        --    ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
        WHERE 
            sh.isactive = 1
            AND sh.isdeleted = 0
            AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
            AND (
                ISNULL(@StateId, 0) = 0
                OR st.id = @StateId
            )
            AND (
                ISNULL(@GenderId, 0) = 0
                OR sd.genderId = @GenderId
            )
            AND (
                ISNULL(@SchoolIds, '0') = '0'
                OR sh.Id IN (
                    SELECT CAST(value AS INT)
                    FROM STRING_SPLIT(@SchoolIds, ',')
                )
            )
            AND (
                ISNULL(@ClassIds, '0') = '0'
                OR cayt.NiepidClassId IN (
                    SELECT CAST(value AS INT)
                    FROM STRING_SPLIT(@ClassIds, ',')
                )
            )
    ) dis
    LEFT JOIN (
        -- Comorbidity Data
        SELECT 
           distinct sd.Id AS StudentId,
            ISNULL(cd.Name, 'Not Assigned') AS Name
        FROM 
            school sh
        INNER JOIN 
            student sd ON sd.schoolid = sh.id
            AND sd.isactive = 1
            AND sd.isdeleted = 0
        INNER JOIN 
            state_lookup st ON st.id = sh.stateid
            AND st.isactive = 1
            AND st.isdeleted = 0
        --INNER JOIN 
        --    AcademicYear ay ON ay.SchoolId = sh.Id 
        --    AND ay.IsActive = 1 
        --    AND ay.IsDeleted = 0
        LEFT JOIN (
            SELECT 
                cc.Name,
                sc.StudentId
            FROM 
                StudentComorbidConditions sc
            INNER JOIN 
                ComorbidConditions cc ON cc.id = sc.ComorbidId
                AND cc.IsActive = 1
                AND cc.IsDeleted = 0
        ) cd ON cd.StudentId = sd.Id


		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

        --LEFT JOIN (
        --    SELECT 
        --        ClassAcademicYearTermId,
        --        StudentId
        --    FROM 
        --        StudentClassEnrolment
        --    WHERE 
        --        iscurrentactive = 1
        --) sce ON sce.StudentId = sd.Id
        --LEFT JOIN 
        --    ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
        WHERE 
            sh.isactive = 1
            AND sh.isdeleted = 0
            AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
            AND (
                ISNULL(@StateId, 0) = 0
                OR st.id = @StateId
            )
            AND (
                ISNULL(@GenderId, 0) = 0
                OR sd.genderId = @GenderId
            )
            AND (
                ISNULL(@SchoolIds, '0') = '0'
                OR sh.Id IN (
                    SELECT CAST(value AS INT)
                    FROM STRING_SPLIT(@SchoolIds, ',')
                )
            )
            AND (
                ISNULL(@ClassIds, '0') = '0'
                OR cayt.NiepidClassId IN (
                    SELECT CAST(value AS INT)
                    FROM STRING_SPLIT(@ClassIds, ',')
                )
            )
    ) com ON dis.StudentId = com.StudentId
    GROUP BY dis.Name
    ORDER BY dis.Name;
END;
GO


IF object_ID(N'[dbo].[sp_UpdateStudent]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudent]
GO
Create   Procedure [dbo].[sp_UpdateStudent]
(
    @Id int,
	@FirstName varchar(256) = NULL,
	@LastName varchar(256) = NULL,
    @SchoolId int = NULL,
    @GenderId int = NULL,
	@DOB datetime,
	@GRNo int,
    @ClassId int = NULL,
    @Aadhar nvarchar(512) = NULL,
    @Address1 nvarchar(512) = NULL,
    @Address2 nvarchar(512) = NULL,
    @Locality int = NULL,
    @CityId int = NULL,
    @TalukId int = NULL,
    @DistrictId int = NULL,
    @StateId int = NULL,
    @CountryId int = NULL,
    @Pincode nvarchar(10) = NULL,
    @BirthCertificateUrl nvarchar(512) = NULL,
    @DisabilityCertificateUrl nvarchar(512) = NULL,
    @UDIDURL nvarchar(512) = NULL,
    @IQReportUrl nvarchar(512) = NULL,
	@DisabilityTypeId INT = NULL,
	@AcademicYear nvarchar(20) = NULL,
	@NumberOfSiblings INT = NULL,
	@FamilyMedicalHistory nvarchar(MAX) = NULL,
	@AcademicYearId int = NULL,
	@TermId int = NULL,
	@ClassAcademicYearTermId int = NULL,

    @IsActive bit = NULL,
    @UpdatedBy int,
    @UpdatedDate datetime,
	@CreatedBy int,
	@CreatedDate datetime,
	@SeverityTypeId int = NULL
)
AS
BEGIN
        UPDATE Student 
        SET
		    FirstName = ISNULL(@FirstName, FirstName),
			LastName = ISNULL(@LastName, LastName),
            SchoolId = ISNULL(@SchoolId,SchoolId),
            GenderId = ISNULL(@GenderId,GenderId),
			DOB		 = ISNULL(@DOB,DOB),
			GRNo	 = ISNULL(@GRNo,GRNo),
            ClassId = ISNULL(@ClassId,ClassId),
            Aadhar = ISNULL(@Aadhar,Aadhar),
            Address1 = ISNULL(@Address1,Address1),
            Address2 = ISNULL(@Address2,Address2),
            Locality = ISNULL(@Locality,Locality),
            CityId = ISNULL(@CityId,CityId),
            TalukId = ISNULL(@TalukId,TalukId),
            DistrictId = ISNULL(@DistrictId,DistrictId),
            StateId = ISNULL(@StateId,StateId),
            CountryId = ISNULL(@CountryId,CountryId),
            Pincode = ISNULL(@Pincode,Pincode),
            BirthCertificateUrl = ISNULL(@BirthCertificateUrl,BirthCertificateUrl),
            DisabilityCertificateUrl = ISNULL(@DisabilityCertificateUrl,DisabilityCertificateUrl),
            UDIDURL = ISNULL(@UDIDURL,UDIDURL),
            IQReportUrl = ISNULL(@IQReportUrl,IQReportUrl),
			DisAbilityTypeId = ISNULL(@DisabilityTypeId, @DisabilityTypeId),
			SeverityTypeId = ISNULL(@SeverityTypeId, @SeverityTypeId),
			AcademicYear = @AcademicYear,
			NumberOfSiblings = ISNULL(@NumberOfSiblings, NumberOfSiblings),
			FamilyMedicalHistory = ISNULL(@FamilyMedicalHistory, FamilyMedicalHistory),
            IsActive = ISNULL(@IsActive,IsActive),
            UpdatedBy = @UpdatedBy,
            UpdatedDate = GETDATE()
        WHERE
            Id = @Id;
        
		
		IF EXISTS (SELECT 1 FROM StudentClassEnrolment where StudentId = @Id and IsCurrentActive = 1)
		BEGIN

			Update StudentClassEnrolment set ClassAcademicYearTermId = @ClassAcademicYearTermId,
											UpdatedBy = @UpdatedBy,  UpdatedDate = GETDATE()
					Where StudentId = @Id AND Id = (Select top 1 Id from StudentClassEnrolment Where StudentId = @Id and IsCurrentActive = 1)

		END
		ELSE
		BEGIN
				INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId,IsCurrentActive, 
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					Values(@Id, @ClassAcademicYearTermId, 1, @UpdatedBy, GETDATE(),@UpdatedBy, GETDATE(),0)

		END

		
		Select @Id
		EXEC [sp_UpdateStudentIsProfileCompleted] @Id
END
GO


IF object_ID(N'[dbo].[sp_GetBAStudentAssessmentByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetBAStudentAssessmentByStudentId]
GO
Create   Procedure [dbo].[sp_GetBAStudentAssessmentByStudentId]
(
	@Id int,
	@AcademicYear nvarchar(25),
	@TermId int = NULL
)
AS 
BEGIN
    
	If(@AcademicYear Is Null)
		Begin
			Select  @AcademicYear = AcademicYear From Student Where Id = @Id;
		End	

	SELECT
		sba.Id,
		sba.StudentId,
		sba.AreaId,
		sba.SubAreaId,
		sba.CheckListId,
		sba.ResponseId,
		sba.AssessmentDate,
		bca.IsAboveFourteenArea,
		sba.AcademicYear,
		sba.TermId
	FROM Student_BA_Assessment sba
	Join BA_CheckList bca
		ON bca.Id =  sba.CheckListId
	WHERE StudentId = @Id 
			And AcademicYear = Case When @TermId = 0 Then AcademicYear Else @AcademicYear End 
			And TermId = @TermId
END
GO


IF object_ID(N'[dbo].[sp_GoverComorbidityTypRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GoverComorbidityTypRpt]
GO

Create   Procedure [dbo].[sp_GoverComorbidityTypRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id 
			,IsNull(cd.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN (
			SELECT cc.Name
				,sc.StudentId
			FROM StudentComorbidConditions sc
			INNER JOIN ComorbidConditions cc ON cc.id = sc.ComorbidId
				AND cc.IsActive = 1
				AND cc.IsDeleted = 0
			) cd ON cd.StudentId = sd.Id
		
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.NiepidClassId IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteTeacher]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteTeacher]
GO

Create   Procedure [dbo].[sp_DeleteTeacher]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
	DECLARE @UserId int
	DECLARE @TeacherEmail nvarchar(512)
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE Educator
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
		Select @TeacherEmail = Email FROM Educator Where Id = @Id
		Select @UserId = Id FROM AspNetUsers Where Email = @TeacherEmail
		EXEC [sp_DeleteUser] @UserId, @DeletedBy
    END
    ELSE
    BEGIN
        UPDATE Educator
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
		Select @TeacherEmail = Email FROM Educator Where Id = @Id
		Select @UserId = Id FROM AspNetUsers Where Email = @TeacherEmail
		EXEC [sp_DeleteUser] @UserId, @DeletedBy
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetBACheckList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetBACheckList]
GO
Create   Procedure [dbo].[sp_GetBACheckList]
	@IsAboveFourteenArea bit
AS
BEGIN
	SELECT
		bcl.Id,
		bcl.SubAreaId,
		bcl.AreaId,
		bcl.Name,
		bsa.Name AS SubAreaName,
		a.Name AS AreaName,
		bcl.DisplayOrder,
		bcl.IsAboveFourteenArea,
		bcl.IsActive,
		bcl.IsDeleted,
		res.GroupId AS ResponseGroupId
	FROM BA_CheckList bcl
	LEFT JOIN BA_SubArea bsa
		ON bsa.Id = bcl.SubAreaId
		AND bsa.IsAboveFourteenArea = @IsAboveFourteenArea
	LEFT JOIN BA_Area a
		ON a.Id = bsa.AreaId
		AND a.IsAboveFourteenArea = @IsAboveFourteenArea
	LEFT JOIN (SELECT
    GroupId,
    MAX(CASE WHEN DisplayOrder = 1 THEN Name END) AS Response1,
    MAX(CASE WHEN DisplayOrder = 2 THEN Name END) AS Response2,
    MAX(CASE WHEN DisplayOrder = 3 THEN Name END) AS Response3
FROM
    BA_Response
GROUP BY
    GroupId) res
	ON res.GroupId = bcl.ResponseGroupId
	WHERE bcl.IsActive = 1 AND bcl.IsDeleted = 0 AND bcl.IsAboveFourteenArea = @IsAboveFourteenArea
ORDER BY bcl.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GetUsers]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetUsers]
GO
--exec sp_GetUsers null,null,null,null,null
Create   Procedure [dbo].[sp_GetUsers]
(
@Filter varchar(512) = '',
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@Status bit = true
)
as
Begin
SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' + @Filter + '%'
End
 IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
select COUNT(*) OVER() AS TotalRecords,
    u.Id,u.FirstName,u.LastName, s.Name SchoolName,u.SchoolId, r.Name RoleName,r.Id RoleId,
	u.Email,u.LastLoginDate,u.CreatedDate, 
	u.IsActive from AspNetUsers u
	join School s on s.Id = u.SchoolId
	join UserRoles ur on u.Id = ur.UserId
	join Role r on r.Id = ur.RoleId
	join AspNetUsers uc on uc.Id = u.Id
	Where IsNULL(u.IsActive, 1) = @Status and IsNULL(u.IsDeleted,0) = 0 
	and (@condition = '%%' OR u.FirstName Like  @condition OR u.LastName Like @condition OR 
	      s.Name Like @condition  OR r.Name Like @condition OR u.CreatedDate Like @condition)
	ORDER BY 
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN u.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN u.Id END desc,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'asc' THEN u.FirstName END,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'desc' THEN u.FirstName END desc,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'asc' THEN u.LastName END,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'desc' THEN u.LastName END desc,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'asc' THEN r.Name END,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'desc' THEN r.Name END desc,
	CASE WHEN @SortBy = 'SchoolName' and @SortDirection = 'asc' THEN s.Name END,
	CASE WHEN @SortBy = 'SchoolName' and @SortDirection = 'desc' THEN s.Name END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN u.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN u.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN u.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN u.CreatedDate END desc

	OFFSET (@PageNumber-1)*@PageSize ROWS
	FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]
GO

Create   Procedure [dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Class NVARCHAR(512) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int, StudentName nvarchar(512))
DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int,AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @SchoolId int
Declare @StudentId int
Declare @StudentName nvarchar(512)

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4

SELECT @SchoolId = SchoolId FROM Educator Where Id = @TeacherId

INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentIdTbl (Id, StudentName)
Select s.id, s.FirstName + ' ' + s.LastName FROM StudentClassEnrolment sce 
		 JOIN Student s ON sce.StudentId = s.Id
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where s.SchoolId = @SchoolId
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)
		   GROUP BY s.id, s.FirstName + ' ' + s.LastName

INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentCursor cursor FOR SELECT Id, StudentName FROM @StudentIdTbl 
	OPEN StudentCursor
	FETCH NEXT FROM StudentCursor INTO @StudentId, @StudentName
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO @ActivityTrackerProgress (Id, AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						EXEC sp_ActivityTrackerProgressTermRpt @StudentId, @AcademicYear, @Term;

			Delete FROM @ActivityTrackerProgress where IsTotal = 0

			UPDATE @ActivityTrackerProgress SET AreaName = @StudentName Where AreaName = 'Total'
				
			FETCH NEXT FROM StudentCursor INTO @StudentId, @StudentName

		END
		CLOSE StudentCursor
	DEALLOCATE StudentCursor 
	   	 

	


	SELECT * FROM @ActivityTrackerProgress
END
GO


IF object_ID(N'[dbo].[sp_GetBAAreaList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetBAAreaList]
GO
Create   Procedure [dbo].[sp_GetBAAreaList]
	@IsAboveFourteenArea bit = NULL
AS
BEGIN
	SELECT 
		Id,
		Name,
		DisplayOrder,
		IsAboveFourteenArea,
		IsActive,
		IsDeleted
	FROM BA_Area
	WHERE IsActive = 1 AND IsDeleted = 0 and (@IsAboveFourteenArea is null OR IsAboveFourteenArea = @IsAboveFourteenArea)
	Order by DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GetUserRolesForUser]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetUserRolesForUser]
GO
--exec sp_GetTeachers null,1,25,null,null
Create   Procedure [dbo].[sp_GetUserRolesForUser]
(
@UserId int = null,
@Email varchar(512) = null
)
as
Begin
SET NOCOUNT ON;

IF @UserId IS NOT NULL
BEGIN 
		Select * FROM UserRoles Where UserId = @UserId
END
ELSE
BEGIN
	Select * FROM UserRoles ur 
			JOIN AspNetUsers u on u.Id = ur.UserId
			Where u.Email = @Email
END

End
GO


IF object_ID(N'[dbo].[sp_UserTwoFAUpdate]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UserTwoFAUpdate]
GO
Create   Procedure [dbo].[sp_UserTwoFAUpdate]
(
	@UserName nvarchar(256),
	@TwoFactorEnabled bit,
	@AuthenticatorAppSecretKey nvarchar(2000) = null
)
AS
BEGIN
UPDATE AspNetUsers SET
	TwoFactorEnabled = @TwoFactorEnabled,
	AuthenticatorAppSecretKey = ISNULL(@AuthenticatorAppSecretKey, AuthenticatorAppSecretKey)
WHERE UserName = @UserName
END
GO


IF object_ID(N'[dbo].[sp_GetAreaById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAreaById]
GO
Create   Procedure [dbo].[sp_GetAreaById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        Area
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetUserRoleById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetUserRoleById]
GO
Create   Procedure [dbo].[sp_GetUserRoleById]
(
@Id int
)
as
Begin

select ur.*,u.FirstName + ' ' + u.LastName as UserName, r.Name From UserRoles ur
join AspNetUsers u on ur.UserId = u.Id
join Role r on r.Id = ur.RoleId
Where ur.IsActive = 1 and ur.Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_UpdateUserRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateUserRole]
GO
Create   Procedure [dbo].[sp_UpdateUserRole]
(
@Id int,
@UserId int,
@RoleId int,
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)

as 
BEGIN
	update UserRoles set
    UserId = ISNULL(@UserId,UserId),
    RoleId = ISNULL(@RoleId, RoleId),
    IsActive = ISNULL(@IsActive,IsActive),
    UpdatedBy = @UpdatedBy,
    UpdatedDate = GETDATE()
    where Id = @Id;
    select @Id;

END
GO


IF object_ID(N'[dbo].[sp_GetArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetArea]
GO
--exec sp_GetFamilies null,2,25,null,null
Create   Procedure [dbo].[sp_GetArea]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from Area Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%'

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GetUserById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetUserById]
GO

Create   Procedure [dbo].[sp_GetUserById]
(
    @Id int
)
AS
BEGIN
   select COUNT(*) OVER() AS TotalRecords,
    u.Id,u.FirstName,u.LastName,u.SchoolId, r.Name RoleName,r.Id RoleId,
	u.Email,u.EmailConfirmed,u.Phone, u.LastLoginDate,u.CreatedDate, u.UpdatedBy, u.UpdatedDate, u.CreatedBy,
	u.IsActive from AspNetUsers u
	left join UserRoles ur on u.Id = ur.UserId
	left join Role r on r.Id = ur.RoleId
	Where u.Id = @Id
	
END
GO


IF object_ID(N'[dbo].[sp_UpdateUserLastLoignDate]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateUserLastLoignDate]
GO

Create   Procedure [dbo].[sp_UpdateUserLastLoignDate]
(
@Id int
)
as
BEGIN
  -- Update User Data ---
	 Update AspNetUsers Set
		LastLoginDate = GETDATE(),
		UpdatedBy = @Id,
		UpdatedDate = GETDATE()
		Where Id = @Id
	 Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllStudentBaseLineIdByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllStudentBaseLineIdByStudentId]
GO
create   PROC [dbo].[sp_GetAllStudentBaseLineIdByStudentId] (@StudentId INT)  
AS  
BEGIN  
    SELECT * FROM StudentBaseLine WHERE StudentId = @StudentId
END
GO


IF object_ID(N'[dbo].[sp_GetUserAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetUserAuditLog]
GO
Create   Procedure [dbo].[sp_GetUserAuditLog]
(
	@Id int NULL
)
As
Begin
    Select     
	    u.Id,
		u.ParentId,
        u.UserId,		
	    u.FirstName,
		u.LastName,
		u.Email,
		u.EmailConfirmed,
		u.Phone,
		s.Name As SchoolName,
		u.TwoFactorEnabled,
		u.IsActive,
		au.FirstName+' '+au.LastName As UpdatedBy,
		u.UpdatedDate,
		u.Activity,
		u.Id
	From AspNetUsersHistory u
		Left Join School s On u.SchoolId = s.Id	
		Left Join AspNetUsers au on u.UpdatedBy = au.Id
	Where IsNull(@Id,0) = 0 Or u.UserId = @Id
	--Order By u.UserId Asc, u.Id Asc,isnull(u.ParentId,0) Asc
	Order By u.Id DESC

End
GO


IF object_ID(N'[dbo].[sp_UpdateUser]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateUser]
GO

Create   Procedure [dbo].[sp_UpdateUser]
(
@Id int,
@FirstName nvarchar(256) = null,
@LastName nvarchar(256) = null,
@Email nvarchar(512) = null,
@Phone varchar(20) = null,
@SchoolId int = null,
@LastLoginDate datetime null = null,
@IsActive bit = null,
@CreatedBy int  = null,
@CreatedDate datetime = null,
@UpdatedBy int,
@UpdatedDate datetime,
@PasswordHash nvarchar(max) = null,
@TempPasswordHash nvarchar(max) = null
)
as
BEGIN
  -- Update User Data ---
	 Update AspNetUsers Set
	    FirstName = IsNull(@FirstName, FirstName),
		LastName = IsNull(@LastName, LastName),
		Email = IsNull(@Email, Email),
		Phone = IsNull(@Phone, Phone),
		UserName = IsNull(@Email, Email),
		PasswordHash = IsNull(@PasswordHash,PasswordHash),
		SchoolId = IsNull(NULLIF(@SchoolId,0),SchoolId),
		--LastLoginDate = IsNull(@LastLoginDate,LastLoginDate),
		IsActive = IsNull(@IsActive, IsActive),
		UpdatedBy = @UpdatedBy,
		UpdatedDate = GETDATE()
		Where Id = @Id
	 Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllStudentActivityTrackerEntries]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllStudentActivityTrackerEntries]
GO
Create   Procedure [dbo].[sp_GetAllStudentActivityTrackerEntries]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
As
Begin
 SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

 Select 
  COUNT(*) OVER() AS TotalRecords,
  a.Id,
  a.AcademicYear,
  t.Id as TermId,
  t.[Description] as Term,
  s.Id as StudentId,
  s.FirstName +' '+s.LastName as StudentName,
  a.MajorImprovements,
  a.AreasToBeImprovedOnNextYear,
  a.BehaviouralObservations,
  a.IsDeleted 
 from StudentActivityTracker a
 join Settings t on a.TermId = cast( t.[Value] as int)
 Join Student s on a.StudentId = s.Id
 Where t.[key] = 'Term' And
       IsNull(a.IsDeleted, 0) = 0 And
	   @Filter is null or 
		(Lower(a.AcademicYear) Like '%'+lower(@Filter)+'%' Or
		 Lower(t.[Description]) Like '%'+lower(@Filter)+'%' Or
		 Lower(s.FirstName) Like '%'+lower(@Filter)+'%' Or
		 Lower(s.LastName) Like '%'+lower(@Filter)+'%')

		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN a.Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN a.Id END desc,
		CASE WHEN @SortBy = 'AcademicYear' and @SortDirection = 'asc' THEN a.AcademicYear END,
		CASE WHEN @SortBy = 'Term' and @SortDirection = 'asc' THEN t.[Description] END,
		CASE WHEN @SortBy = 'StudentName' and @SortDirection = 'asc' THEN s.FirstName END desc		

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY 

 
End
GO


IF object_ID(N'[dbo].[sp_GetTermAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTermAuditLog]
GO
Create   Procedure [dbo].[sp_GetTermAuditLog]
(
    @Id int NULL
)
AS
BEGIN
    Select
        th.Id,
		th.ParentId,
        th.TermId,
        th.Name As TermName,
        th.IsCurrentActive,
        th.StartDate,
        th.EndDate,
        ay.Name As AcademicYear,
        s.Name As SchoolName,
        th.IsActive,
        th.CreatedBy,
        th.CreatedDate,
        au.FirstName + ' ' + au.LastName As UpdatedBy,
        th.UpdatedDate,
        th.IsDeleted,
        th.Activity,
        th.HistoryCreatedDate,
        th.HistoryUpdatedBy
    From TermHistory th
    Join AcademicYear ay on th.AcademicYearId = ay.Id
    Join School s on th.SchoolId = s.Id
    Left Join AspNetUsers au on th.UpdatedBy = au.Id
    Where IsNull(@Id, 0) = 0 Or th.TermId = @Id
    Order By th.Id Asc;
END
GO


IF object_ID(N'[dbo].[sp_UpdatetShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdatetShortTermGoal]
GO
Create   Procedure [dbo].[sp_UpdatetShortTermGoal]
(
@Id int,
@LongTermGoalId int = NULL,
@Name nvarchar(512) = Null,
@Description nvarchar(max) = Null,
@MultiLanguageStr nvarchar(max) = Null,
@ExternalUrl nvarchar(512) = Null,
@FlashCardUrl nvarchar(512) = Null,
@DisplayOrder int = Null,
@CreatedBy int = Null,
@CreatedDate datetime = Null,
@UpdatedBy int = Null,
@UpdatedDate datetime = Null,
@IsActive bit = NULL
)

as

Begin
Update ShortTermGoal Set
LongTermGoalId = ISNULL(@LongTermGoalId,LongTermGoalId),
Name = ISNULL(@Name,Name),
Description = ISNULL(@Description,Description),
MultiLanguageStr = ISNULL(@MultiLanguageStr,MultiLanguageStr),
ExternalUrl = ISNULL(@ExternalUrl,ExternalUrl),
FlashCardUrl = ISNULL(@FlashCardUrl,FlashCardUrl),
DisplayOrder = ISNULL(@DisplayOrder,DisplayOrder),
IsActive = ISNULL(@IsActive,IsActive),
UpdatedBy = @UpdatedBy,
UpdatedDate = GETDATE()  Where Id = @Id

Select @Id
End
GO


IF object_ID(N'[dbo].[sp_GetAllSettings]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllSettings]
GO
Create   Procedure [dbo].[sp_GetAllSettings](
@Filter varchar(512) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'desc'
)AS
Begin

	Declare @condition varchar(1000)
	if(@Filter is null)
	Begin
	Set @condition = '%%'
	End
	else
	Begin
	Set @condition = '%' + @Filter + '%'
	End
	  IF @PageNumber IS NULL
		BEGIN
			SET @PageNumber = 1
		END
    
		IF @PageSize IS NULL
		BEGIN
			SET @PageSize = 25
		END

  Select
	COUNT(*) OVER() AS TotalRecords,
	s.Id,
	s.[Key],
	s.[Description],
	s.[Value],
	s.IsDeleted,
	s.DisplayOrder,	
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate
 From Settings s
 Where 	
	(@condition = '%%' OR s.[Key] Like  @condition OR s.[Description] Like @condition)	
 ORDER BY 
	CASE WHEN @SortBy = 'Key' and @SortDirection = 'asc' THEN s.[Key] END,
	CASE WHEN @SortBy = 'Key' and @SortDirection = 'desc' THEN s.[Key] END desc

 OFFSET (@PageNumber-1)*@PageSize ROWS
 FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GetTeachersBySchoolForReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTeachersBySchoolForReport]
GO
Create   Procedure [dbo].[sp_GetTeachersBySchoolForReport](
 @SchoolId int = 0
)AS
Begin
  Select 
	Id,
	[Name] 
  From Educator 
  Where (@SchoolId = 0 Or SchoolId = @SchoolId)
  And IsActive = 1 And IsNUll(IsDeleted,0) = 0 
  Order By [Name] Asc;
End
GO


IF object_ID(N'[dbo].[sp_UpdateTeacher]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateTeacher]
GO

Create   Procedure [dbo].[sp_UpdateTeacher]
(
    @Id int,
	@FirstName nvarchar(256) = Null,
	@LastName nvarchar(256) = Null,
    @SchoolId int = Null,
    @GenderId int = Null,
	@Qualification int = Null,
    @Address1 nvarchar(512) = Null,
    @Address2 nvarchar(512) = Null,
    @Locality int = Null,
    @CityId int = Null,
    @TalukId int = Null,
    @DistrictId int = Null,
    @StateId int = Null,
    @CountryId int = Null,
    @Pincode nvarchar(10) = Null,
	@Phone nvarchar(20) = Null,
	@Email nvarchar(512) = Null,
	@TeacherTypeId int = Null,
	@TeacherCertificationUrl nvarchar(512) = Null,
	@RCICertificationUrl nvarchar(512) = Null,
	@Experience int = Null,
	@TrainingAndDevelopment nvarchar(max) = Null,
	@IsAdmin bit = Null,
    @IsActive bit = Null,
	@Aadhar nvarchar(max),
	@AadharFrontUrl nvarchar(max),
	@AadharBackUrl nvarchar(max),
    @CreatedBy int = Null,
    @CreatedDate datetime = Null,
    @UpdatedBy int = Null,
    @UpdatedDate datetime
)
AS
BEGIN
        -- Update Teacher Data --
        Update Educator Set
            FirstName = IsNull(@FirstName, FirstName),
			LastName = IsNull(@LastName, LastName),
		    SchoolId = IsNull(@SchoolId, SchoolId),
            GenderId = IsNull(@GenderId, GenderId),
			Qualification = IsNull(@Qualification, Qualification),
            Address1 = IsNull(@Address1, Address1),
            Address2 = IsNull(@Address2, Address2),
            Locality = IsNull(@Locality, Locality),
            CityId = IsNull(@CityId, CityId),
            TalukId = IsNull(@TalukId, TalukId),
            DistrictId = IsNull(@DistrictId, DistrictId),
            StateId = IsNull(@StateId, StateId),
            CountryId = IsNull(@CountryId, CountryId),
            Pincode = IsNull(@Pincode, Pincode),
			Phone = IsNull(@Phone, Phone),
			Email = IsNull(@Email, Email),
			TeacherTypeId = IsNull(@TeacherTypeId, TeacherTypeId),
			TeacherCertificationUrl = IsNull(@TeacherCertificationUrl, TeacherCertificationUrl),
			RCICertificationUrl = IsNull(@RCICertificationUrl, RCICertificationUrl),
			Experience = IsNull(@Experience, Experience),
			TrainingAndDevelopment = IsNull(@TrainingAndDevelopment, TrainingAndDevelopment),
            IsAdmin = IsNull(@IsAdmin, IsAdmin),
			Aadhar = IsNull(@Aadhar, Aadhar),
			AadharFrontUrl = IsNull(@AadharFrontUrl, AadharFrontUrl),
			AadharBackUrl = IsNull(@AadharBackUrl, AadharBackUrl),
			IsActive = IsNull(@IsActive, IsActive),
			CreatedDate = CreatedDate,
			CreatedBy = CreatedBy,
            UpdatedBy = @UpdatedBy,
            UpdatedDate = GetDate()
      Where Id = @Id
        SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllPtmList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllPtmList]
GO
Create   Procedure [dbo].[sp_GetAllPtmList](
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
As
Begin
SET NOCOUNT ON;
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
Select 
		COUNT(*) OVER() AS TotalRecords,
		ptm.Id,
		ptm.MeetingDate,
		ptm.AcademicYear,	
		s.FirstName +' '+s.LastName as StudentName,
		ptm.CreatedBy,
		ptm.CreatedDate,
		ptm.UpdatedBy,
		ptm.UpdatedDate
	From PTMDetails ptm 
	Join Student s On ptm.StudentId = s.Id
	Where IsNull(ptm.IsDeleted, 0) = 0 And IsNull(s.IsDeleted,0) = 0 And
	 @Filter is null or 
		(Lower(ptm.AcademicYear) Like '%'+lower(trim(@Filter))+'%' Or		 
		 Lower(s.FirstName) Like '%'+lower(trim(@Filter))+'%' Or
		 Lower(s.LastName) Like '%'+lower(trim(@Filter))+'%')
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN ptm.Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN ptm.Id END desc,
		CASE WHEN @SortBy = 'AcademicYear' and @SortDirection = 'asc' THEN ptm.AcademicYear END,		
		CASE WHEN @SortBy = 'StudentName' and @SortDirection = 'asc' THEN (s.FirstName +' '+s.LastName) END desc		

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY 
End
GO


IF object_ID(N'[dbo].[sp_GetTeachers]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTeachers]
GO
--exec sp_GetTeachers null,1,25,null,null
Create   Procedure [dbo].[sp_GetTeachers]
(
@Filter varchar(512) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'desc',
@Status bit = true,
@SchoolId int = 0
)
as
Begin
SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' +Trim(@Filter) + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
select COUNT(*) OVER() AS TotalRecords,
    s.Id,s.Name,s.FirstName,s.LastName,st.Id StateId,st.Name StateName,d.Id DistrictId,d.Name DistrictName, c.Id CityId, c.Name CityName,
	t.Id TalukId,t.Name TalukName,	s.Address1,s.Address2,s.Locality,s.Pincode,s.Phone,s.Email,s.CreatedDate,
	ct.Id CountryId, ct.Name CountryName,s.Phone,s.IsAdmin,s.IsActive,
	isnull(au.emailconfirmed,0) EmailConfirmed
	from Educator s
	join State_LookUp st on s.StateId = st.Id
	join City_LookUp c on s.CityId = c.Id
	join District_LookUp d on s.DistrictId = d.Id
	join Taluk_LookUp t on s.TalukId = t.Id
	join Country_LookUp ct on s.CountryId = ct.Id
	left join AspNetUsers au on s.Email = au.Email
	Where IsNull(s.IsDeleted, 0) = 0 AND 
	IsNull(s.IsActive, 1) = @Status AND
	(IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) AND
	(@condition = '%%' OR s.Name Like  @condition OR s.Phone Like @condition 
	  --   OR s.Address1 Like @condition OR s.Address2 Like @condition OR st.Name Like @condition OR 
	  --   c.Name Like @condition OR d.Name Like @condition OR t.Name Like @condition OR ct.Name Like @condition
		 --OR s.Pincode Like @condition OR s.Locality Like @condition
		 )
	ORDER BY
 	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN s.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN s.Id END desc,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN s.Name END,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN s.Name END desc,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'asc' THEN s.FirstName END,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'desc' THEN s.FirstName END desc,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'asc' THEN s.LastName END,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'desc' THEN s.LastName END desc,
	CASE WHEN @SortBy = 'State' and @SortDirection = 'asc' THEN st.Name END,
	CASE WHEN @SortBy = 'State' and @SortDirection = 'desc' THEN st.Name END desc,
	CASE WHEN @SortBy = 'District' and @SortDirection = 'asc' THEN d.Name END,
	CASE WHEN @SortBy = 'District' and @SortDirection = 'desc' THEN d.Name END desc,
	CASE WHEN @SortBy = 'City' and @SortDirection = 'asc' THEN c.Name END,
	CASE WHEN @SortBy = 'City' and @SortDirection = 'desc' THEN c.Name END desc,
	CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'asc' THEN t.Name END,
	CASE WHEN @SortBy = 'Taluk' and @SortDirection = 'desc' THEN t.Name END desc,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'asc' THEN s.Phone END,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'desc' THEN s.Phone END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN s.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN s.IsActive END desc,
	CASE WHEN @SortBy = 'IsAdmin' and @SortDirection = 'asc' THEN s.IsAdmin END,
	CASE WHEN @SortBy = 'IsAdmin' and @SortDirection = 'desc' THEN s.IsAdmin END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN s.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN s.CreatedDate END desc

	OFFSET (@PageNumber-1)*@PageSize ROWS
	FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_UpdateTaluk]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateTaluk]
GO


-- Create Stored Procedure for Updating Taluk
Create   Procedure [dbo].[sp_UpdateTaluk]
(
    @Id int,
    @Name nvarchar(512) = NULL,
    @DistrictId int = NULL,
    @IsActive bit = NULL,
	@CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    UPDATE Taluk_LookUp 
    SET 
        Name = ISNULL(@Name, Name),
        DistrictId = ISNULL(@DistrictId, DistrictId),
        IsActive = ISNULL(@IsActive, IsActive),
        UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
        UpdatedDate = GETDATE()
    WHERE 
        Id = @Id

    SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllPtmDetailsByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllPtmDetailsByStudentId]
GO
Create   Procedure [dbo].[sp_GetAllPtmDetailsByStudentId]
(
	@StudentId int
)
As
Begin
	Select 
		ptm.Id,
		ptm.MeetingDate,
		ptm.AcademicYear,
		ptm.ClassAcademicYearTermId,
		ptm.DiscussionSummary,
		ptm.BehaviouralObservation,
		ptm.Challenges,
		ptm.TeachersFeedback,
		ptm.ParentFeedback,
		ptm.CreatedBy,
		ptm.CreatedDate,
		ptm.UpdatedBy,
		ptm.UpdatedDate,
		cayt.name as 'ClassName',
		term.Name as 'TermName'
	From PTMDetails ptm
	LEFT JOIN ClassAcademicYearTerm cayt on ptm.ClassAcademicYearTermId = cayt.Id
	LEFT JOIN Term term on cayt.TermId = term.Id
	Where StudentId = @StudentId And ptm.IsDeleted = 0
	Order By ptm.Id Desc;

	
		
End
GO


IF object_ID(N'[dbo].[sp_GetTeacherById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTeacherById]
GO

Create   Procedure [dbo].[sp_GetTeacherById]
(
    @Id int
)
AS
BEGIN
    SELECT 
        s.* 
    FROM 
        Educator s
    WHERE 
        s.Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_UpdateStudentTherapy]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentTherapy]
GO

Create   Procedure [dbo].[sp_UpdateStudentTherapy]
(
@Id int,
@StudentId int  = null,
@TherapyId int  = null,
@TherapyDate datetime = null,
@NumberOfStudentSessions int = null,
@NumberOfParentSessions int = null,
@Goal nvarchar(Max) = null,
@Observation nvarchar(Max) = null,
@Outcome nvarchar(Max) = null,
@IsActive bit = null,
@CreatedBy int  = null,
@UpdatedBy int
)
as
BEGIN
Declare @academicyear nvarchar(25);
select @academicyear = academicyear from Student where id = @StudentId;
  -- Update Student Therapy Data ---
	 Update StudentTherapy Set
	   StudentId = ISNULL(@StudentId, StudentId),
		TherapyId = ISNULL(@TherapyId, TherapyId),
		TherapyDate = ISNULL(@TherapyDate, TherapyDate),
		NumberOfStudentSessions = ISNULL(@NumberOfStudentSessions, NumberOfStudentSessions),
		NumberOfParentSessions = ISNULL(@NumberOfParentSessions, NumberOfParentSessions),
		Goal = ISNULL(@Goal, Goal),
		Observation = ISNULL(@Observation, Observation),
		Outcome = ISNULL(@Outcome, Outcome),
		AcademicYear = @academicyear,
		UpdatedBy = @UpdatedBy,
		UpdatedDate = GETDATE()
		Where Id = @Id
	 Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllPromptTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllPromptTypes]
GO
Create   Procedure [dbo].[sp_GetAllPromptTypes]
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT * from PromptTypes where IsActive = 1 and IsDeleted = 0
END
GO


IF object_ID(N'[dbo].[sp_GetTeacherByAadhar]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTeacherByAadhar]
GO

Create   Procedure [dbo].[sp_GetTeacherByAadhar]
(
    @Aadhar nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
   Select  top 1 e.* from Educator e
				where e.Aadhar = @Aadhar AND (ISNULL(@SchoolId,'') = '' OR e.SchoolId = @SchoolId)
END
GO


IF object_ID(N'[dbo].[sp_UpdateStudentOtherData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentOtherData]
GO

Create   Procedure [dbo].[sp_UpdateStudentOtherData]
(
    @Id int,
   -- @ClassId int,
	@EducatorId int,
    @Aadhar nvarchar(512),
    @BirthCertificateUrl nvarchar(512) = null,
    @DisabilityCertificateUrl nvarchar(512) = null,
    @UDIDURL nvarchar(512) = null,
    @IQReportUrl nvarchar(512) = null,
	@AadharFrontUrl nvarchar(512) = null,
	@AadharBackUrl nvarchar(512) = null,
	--@AcademicYear varchar(20) = null,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    DECLARE @StudentId int
        -- Update Student Other Data --
        Update Student Set
           -- ClassId = ISNULL(@ClassId, ClassId),
			EducatorId = ISNULL(@EducatorId, EducatorId),
            Aadhar = ISNULL(@Aadhar, Aadhar),
            BirthCertificateUrl = ISNULL(@BirthCertificateUrl, BirthCertificateUrl),
            DisabilityCertificateUrl = ISNULL(@DisabilityCertificateUrl, DisabilityCertificateUrl),
            UDIDURL = ISNULL(@UDIDURL, UDIDURL),
            IQReportUrl = ISNULL(@IQReportUrl, IQReportUrl),
			AadharBackUrl = ISNULL(@AadharBackUrl, AadharBackUrl),
			AadharFrontUrl = ISNULL(@AadharFrontUrl, AadharFrontUrl),
			--AcademicYear = ISNULL(@AcademicYear, AcademicYear),
            UpdatedBy = @UpdatedBy,
            UpdatedDate = GETDATE()
        Where Id = @Id
 
        SELECT * from Student Where Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAllComplianceDocumentsBySchoolId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllComplianceDocumentsBySchoolId]
GO
Create   Procedure [dbo].[sp_GetAllComplianceDocumentsBySchoolId]
(
	@Id int --SchoolId
)
As
Begin
  Select 
	scd.DocumentTypeId as Id,	
	scd.Id As DocumentId,
	scd.Url	
  From  
  School_Compliance_Documents scd    
  Where  (@Id is null or scd.SchoolId = @Id) And IsActive = 1
  Order By scd.Id Asc
End
GO


IF object_ID(N'[dbo].[sp_GetTeacherAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTeacherAuditLog]
GO
Create   Procedure [dbo].[sp_GetTeacherAuditLog]
(
	@Id int NULL
)
As
Begin
    Select     
	    e.Id,
	    e.ParentId,
        e.EducatorId,		
	    e.Name,
		e.FirstName,
		e.LastName,
		s.Name As SchoolName,
		e.Address1,
		e.Address2,
		e.Locality,
		c.Name As CityName,
		t.Name As TalukName,
		d.Name As DistrictName,
		st.Name As StateName,
		cr.Name As CountryName,
		e.Pincode,
		e.Phone,
		e.Email,
		e.GenderId,
		e.TeacherTypeId,
		e.TeacherCertificationURL,
		e.RCICertificationURL,
		e.Experience,
		e.TrainingAndDevelopment,
		e.IsAdmin,
		e.IsActive,
		au.FirstName+' '+au.LastName AS UpdatedBy,
		e.UpdatedDate,
		e.Activity,
		ql.[Name] as Qualification
	From EducatorHistory e
		Join School s On e.SchoolId = s.Id	
		Join City_LookUp c on e.CityId = c.Id
		Join Taluk_LookUp t on e.TalukId = t.Id
		Join District_LookUp d on e.DistrictId = d.Id
		Join State_LookUp st on e.StateId = st.Id
		Join Country_LookUp cr on e.CountryId =cr.Id
		Join Qualification_LookUp ql on e.Qualification = ql.Id
		Left Join AspNetUsers au on e.UpdatedBy = au.Id
	Where IsNull(@Id,0) = 0 Or e.EducatorId = @Id
	--Order By e.EducatorId Asc,isnull(e.ParentId,0) Asc
	Order By e.Id DESC

End
GO


IF object_ID(N'[dbo].[sp_UpdateStudentIsProfileCompleted]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentIsProfileCompleted]
GO
Create   Procedure [dbo].[sp_UpdateStudentIsProfileCompleted]
(
    @StudentId int
)
AS
BEGIN

	DECLARE @IsProfileCompleted bit

	DECLARE @FirstName varchar(256)
	DECLARE @LastName varchar(256)
    DECLARE @SchoolId int
    DECLARE @GenderId int
	DECLARE @DOB datetime
	DECLARE @GRNo int
    DECLARE @ClassId int
    DECLARE @Aadhar nvarchar(512)
    DECLARE @Address1 nvarchar(512)
    DECLARE @Address2 nvarchar(512)
    DECLARE @Locality int
    DECLARE @CityId int
    DECLARE @TalukId int
    DECLARE @DistrictId int
    DECLARE @StateId int
    DECLARE @CountryId int
    DECLARE @Pincode nvarchar(10)
    DECLARE @BirthCertificateUrl nvarchar(512)
    DECLARE @DisabilityCertificateUrl nvarchar(512)
    DECLARE @UDIDURL nvarchar(512)
    DECLARE @IQReportUrl nvarchar(512)
	DECLARE @DisabilityTypeId INT
	DECLARE @AcademicYear nvarchar(20)




        Select 
		    @FirstName = FirstName,
			@LastName = LastName,
            @SchoolId = SchoolId,
            @GenderId = GenderId,
			@DOB = DOB,
			@GRNo = GRNo,
            @ClassId = ClassId,
            @Aadhar = Aadhar,
            @Address1 = Address1,
            @Address2 = Address2,
            @Locality = Locality,
            @CityId = CityId,
            @TalukId = TalukId,
            @DistrictId = DistrictId,
            @StateId = StateId,
            @CountryId = CountryId,
            @Pincode = Pincode,
            @BirthCertificateUrl = BirthCertificateUrl,
            @DisabilityCertificateUrl = DisabilityCertificateUrl,
            @UDIDURL = UDIDURL,
            @IQReportUrl = IQReportUrl,
			@DisAbilityTypeId = DisabilityTypeId,
			@AcademicYear = AcademicYear
			FROM Student
        WHERE
            Id = @StudentId;


		SET @IsProfileCompleted = 1;
		--PRINT '@IsProfileCompleted'
		--PRINT @IsProfileCompleted
		--PRINT '--------------------'

		IF (ISNULL(@FirstName,'') = '')
		BEGIN
		 PRINT '@@FirstName'
		 SET @IsProfileCompleted = 0
		END


		IF (ISNULL(@LastName,'') = '')
		BEGIN
		PRINT '@@LastName'
		 SET @IsProfileCompleted = 0
		END


		IF (ISNULL(@GenderId,'') = '')
		BEGIN
		PRINT '@GenderId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@DOB,'') = '')
		BEGIN
		PRINT '@DOB'
		 SET @IsProfileCompleted = 0
		END

		--IF (ISNULL(@GRNo,'') = '')
		--BEGIN
		-- SET @IsProfileCompleted = 0
		--END

		IF (ISNULL(@Address1,'') = '')
		BEGIN
		PRINT '@@Address1'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@CountryId,'') = '')
		BEGIN
		PRINT '@@CountryId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@StateId,'') = '')
		BEGIN
		PRINT '@@StateId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@CityId,'') = '')
		BEGIN
		PRINT '@@CityId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@DistrictId,'') = '')
		BEGIN
		PRINT '@@DistrictId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@TalukId,'') = '')
		BEGIN
		PRINT '@@TalukId'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@Pincode,'') = '')
		BEGIN
		PRINT '@@Pincode'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@SchoolId,'') = '')
		BEGIN
		PRINT '@@SchoolId'
		 SET @IsProfileCompleted = 0
		END

		--IF (ISNULL(@ClassId,'') = '')
		--BEGIN
		--PRINT '@@ClassId'
		-- SET @IsProfileCompleted = 0
		--END

		--IF (ISNULL(@AcademicYear,'') = '')
		--BEGIN
		--PRINT '@@AcademicYear'
		-- SET @IsProfileCompleted = 0
		--END

		



		----------------- Tab 2


		IF (ISNULL(@DisAbilityTypeId,'') = '')
		BEGIN
		PRINT '@@DisAbilityTypeId'
		 SET @IsProfileCompleted = 0
		END

		IF NOT EXISTS (Select 1 From [Student_Medical_Documents] Where StudentId = @StudentId AND DocumentTypeId = 1)
		BEGIN
		PRINT '@@BirthCertificate'
		 SET @IsProfileCompleted = 0
		END

		IF (ISNULL(@Aadhar,'') = '')
		BEGIN
		PRINT '@@Aadhar'
		 SET @IsProfileCompleted = 0
		END

		IF NOT EXISTS (Select 1 From [Student_Medical_Documents] Where StudentId = @StudentId AND DocumentTypeId = 2)
		BEGIN
		PRINT '@@AadharFront'
		 SET @IsProfileCompleted = 0
		END

		IF NOT EXISTS (Select 1 From [Student_Medical_Documents] Where StudentId = @StudentId AND DocumentTypeId = 3)
		BEGIN
		PRINT '@@AadharBack'
		 SET @IsProfileCompleted = 0
		END


		IF (ISNULL(@UDIDURL,'') = '')
		BEGIN
		PRINT '@UDIDURL'
		 SET @IsProfileCompleted = 0
		END

		IF NOT EXISTS (Select 1 From [Student_Medical_Documents] Where StudentId = @StudentId AND DocumentTypeId = 5)
		BEGIN
		PRINT '@@MedicalDiagnostics (Disability Certificate)'
		 SET @IsProfileCompleted = 0
		END






		--IF (ISNULL(@UDIDURL,'') = '')
		--BEGIN
		-- SET @IsProfileCompleted = 0
		--END
		PRINT '@IsProfileCompleted'
		PRINT @IsProfileCompleted

	UPDATE Student Set IsProfileCompleted = @IsProfileCompleted Where Id = @StudentId


END
GO


IF object_ID(N'[dbo].[sp_GetAllActivityTrackerDocuments]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllActivityTrackerDocuments]
GO
Create   Procedure [dbo].[sp_GetAllActivityTrackerDocuments]
(
    @StudentId int,
	@AcademicYear varchar(25),
	@TermId int,
	@ShortTermGoalId int
)
As
Begin
Select 
	Id,	
	StudentId,
	AcademicYear,
	TermId,
	ShortTermGoalId,
	Url,
	CreatedBy,
	CreatedDate
 From StudentActivityTracker_Documents
 Where StudentId = @StudentId And  AcademicYear = @AcademicYear And TermId = @TermId And ShortTermGoalId = @ShortTermGoalId And isnull(IsActive,1) = 1
 Order by Id desc;
 
End
GO


IF object_ID(N'[dbo].[sp_GetTaluks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTaluks]
GO


-- Create Stored Procedure for Retrieving Taluks with District Name
Create   Procedure [dbo].[sp_GetTaluks]
(
    @Filter varchar(512) = NULL,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'desc',
    @Status bit = TRUE,
    @DistrictId int = NULL -- Add DistrictId as a parameter for filtering by district
)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
    IF (@Filter IS NULL)
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    SELECT COUNT(*) OVER() AS TotalRecords,
            t.Id,
            t.Name,
            t.DistrictId,
            d.Name AS DistrictName,
            t.IsActive,
            t.CreatedBy,
            t.CreatedDate,
            t.UpdatedBy,
            t.UpdatedDate,
            t.IsDeleted
    FROM Taluk_LookUp t
    LEFT JOIN District_LookUp d ON t.DistrictId = d.Id
    WHERE IsNull(t.IsDeleted, 0) = 0 
            AND IsNull(t.IsActive, 1) = @Status 
            AND (COALESCE(@DistrictId, t.DistrictId) = t.DistrictId) -- Filter by DistrictId
            AND (@Filter IS NULL OR LOWER(t.Name) LIKE LOWER(@condition))

    ORDER BY
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN t.Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN t.Id END DESC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'asc' THEN t.Name END ASC,
        CASE WHEN @SortBy = 'Name' AND @SortDirection = 'desc' THEN t.Name END DESC,
        CASE WHEN @SortBy = 'DistrictId' AND @SortDirection = 'asc' THEN t.DistrictId END ASC,
        CASE WHEN @SortBy = 'DistrictId' AND @SortDirection = 'desc' THEN t.DistrictId END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN t.IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN t.IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN t.CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN t.CreatedDate END DESC

    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_UpdateStudentIntervention]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentIntervention]
GO
Create   Procedure [dbo].[sp_UpdateStudentIntervention]
(
	@Id int,
	@StudentId int,
	@InterventionDate datetime,
	@Outcome nvarchar(max),
	@CreatedBy int
	--@AcademicYear nvarchar(20)
)
as
Begin
	Update StudentIntervention Set
		InterventionDate = @InterventionDate,
		Outcome = @Outcome,
		UpdatedBy = @CreatedBy,
		UpdatedDate = GETDATE()
		--AcademicYear=@AcademicYear
	Where Id = @Id --and AcademicYear = @AcademicYear
	Select @Id
End
GO


IF object_ID(N'[dbo].[sp_GetAllActiveClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAllActiveClasses]
GO
CREATE   Procedure [dbo].[sp_GetAllActiveClasses]
(
@Id int = 0,
@AcademicYear nvarchar(256) = null
)
as
Begin
Select ClassId,Name,ClassName,SchoolId,NipedClassId from (select c.Id as ClassId, c.Name +' | '+s.Name as [Name],c.Name as ClassName,c.SchoolId,
c.NiepidClassId as NipedClassId,RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId 
From ClassAcademicYearTerm c
inner join AcademicYear AY on AY.SchoolId = c.SchoolId and AY.Id = c.AcademicYearId and ((ISNULL(@AcademicYear, '') != '' AND AY.Name = @AcademicYear) OR (ISNULL(@AcademicYear, '') = '' AND AY.IsCurrentActive = 1)) 
inner join school s on s.id = c.SchoolId and s.IsActive = 1 and s.IsDeleted = 0
Where c.IsActive = 1 and isnull(c.IsDeleted,0) = 0 
)T
where RankId = 1
End
GO


IF object_ID(N'[dbo].[sp_GetTalukById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetTalukById]
GO


-- Create Stored Procedure for Getting Taluk by Id
Create   Procedure [dbo].[sp_GetTalukById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        Taluk_LookUp
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_UpdateStudentGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentGoal]
GO

Create   Procedure [dbo].[sp_UpdateStudentGoal]( 
  @Id int,
  @StudentId int,
  @IsCompleted bit,
  @CompletedDate datetime,
  @UpdatedBy int,
  @UpdatedDate datetime
) As
Begin
	Update Student_Goal Set
	IsCompleted   = @IsCompleted,
	CompletedDate = @CompletedDate,	
	UpdatedBy     = @UpdatedBy,
	UpdatedDate   = @UpdatedDate
 Where StudentId = @StudentId And Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_GetAffiliations]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAffiliations]
GO
Create   Procedure [dbo].[sp_GetAffiliations]
(
@Id int 
)
as

Begin
Select * from School_Affiliations where SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_GetStudentTherapyById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentTherapyById]
GO
Create   Procedure [dbo].[sp_GetStudentTherapyById]
(
@Id int

)
as

Begin
select  s.Id,
        s.StudentId,
		s.TherapyId,
		s.TherapyDate,
		s.NumberOfStudentSessions,
		s.NumberOfParentSessions,
		s.Goal,
		s.Observation,
		s.Outcome,
		s.IsActive,r.TherapyName from StudentTherapy s
	join Therapy_Lookup r on s.TherapyId = r.Id
	Where s.Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_UpdateStudentBaselineFreeze]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentBaselineFreeze]
GO
Create   Procedure [dbo].[sp_UpdateStudentBaselineFreeze]
    @StudentId INT
AS
BEGIN
    SET NOCOUNT ON;

   UPDATE s
    SET 
        s.IsBaselineFreeze = 1,
        s.BaselineFreezeAcademicYear = ay.Name
     FROM 
        Student s
		inner JOIN (Select top 1 * FROM StudentClassEnrolment where StudentId = @StudentId order by CreatedDate desc) sce on sce.StudentId = s.Id
		inner JOIN ClassAcademicYearTerm cayt on sce.ClassAcademicYearTermId = cayt.Id 
   inner JOIN 
        AcademicYear ay ON cayt.AcademicYearId = 	ay.Id
    WHERE 
        s.Id = @StudentId;
END
GO


IF object_ID(N'[dbo].[sp_GetActivityTrackerById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetActivityTrackerById]
GO
Create   Procedure [dbo].[sp_GetActivityTrackerById](
  @Id int
)As
Begin
	Select 
		Id,
		StudentId,
		AcademicYear,
		TermId	
    From StudentActivityTracker Where Id = @Id;
End
GO


IF object_ID(N'[dbo].[sp_GetStudentTherapyAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentTherapyAuditLog]
GO
Create   Procedure [dbo].[sp_GetStudentTherapyAuditLog]
(
	@Id int NULL
)
As
Begin
	Select 
		st.Id,
		st.ParentId,
		st.StudentTherapyId,
		st.StudentId,
		s.FirstName+' '+s.LastName As StudentName,
		st.TherapyId,
		tl.TherapyName,
		st.TherapyDate,
		st.NumberOfStudentSessions,
		st.NumberOfParentSessions,
		st.Goal,
		st.Observation,
		st.Outcome,
		st.IsACtive,
		st.Activity,
		au.FirstName+' '+au.LastName As UpdatedBy,
		st.UpdatedDate

	From StudentTherapyHistory st
	Join Therapy_LookUp tl on st.TherapyId = tl.Id
	Join Student s on st.studentid = s.id
	Left Join AspNetUsers au on st.UpdatedBy = au.Id
	Where IsNull(@Id,0) = 0 Or st.StudentId = @Id
	--Order By st.StudentId Asc,st.StudentTherapyId Asc, isnull(st.ParentId,0) Asc;
	Order By st.Id DESC
End
GO


IF object_ID(N'[dbo].[sp_UpdateStudentActivityTrackerGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateStudentActivityTrackerGoal]
GO
Create   Procedure [dbo].[sp_UpdateStudentActivityTrackerGoal](   
  @Id int,  
  @StudentId int,  
  @Status INT,
  @ProgressPrompt INT,
  @UpdatedBy int,  
  @UpdatedDate datetime  
) As  
Begin  

IF (@Status = 4)
BEGIN
	Delete FROM StudentActivityTrackerGoal Where Id = @Id  
END
ELSE
BEGIN

	 Update StudentActivityTrackerGoal Set  
	 Status = @Status,
	 ProgressPrompt = @ProgressPrompt,
	 UpdatedBy     = @UpdatedBy,  
	 UpdatedDate   = @UpdatedDate  
	 Where StudentId = @StudentId And Id = @Id  
END
End
GO


IF object_ID(N'[dbo].[sp_GetActiveStudentBaseLineIdByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetActiveStudentBaseLineIdByStudentId]
GO
CREATE   PROC [dbo].[sp_GetActiveStudentBaseLineIdByStudentId] (@Id INT)  
AS  
BEGIN  
    DECLARE @StudentBaseLineId INT = (SELECT TOP 1 id from StudentBaseLine WHERE StudentId = @Id AND IsFreeze = 0)  
    
    IF @StudentBaseLineId > 0
        SELECT * FROM StudentBaseLine WHERE Id = @StudentBaseLineId
    ELSE
        SELECT NULL
END
GO


IF object_ID(N'[dbo].[sp_GetStudentTherapies]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentTherapies]
GO
Create   Procedure [dbo].[sp_GetStudentTherapies]
(
@Id int
)

as

Begin
select  COUNT(*) OVER() AS TotalRecords,
        s.Id,
		s.StudentId,
		s.TherapyId,
		s.TherapyDate,
		s.NumberOfStudentSessions,
		s.NumberOfParentSessions,
		s.Goal,
		s.AcademicYear,
		s.Observation,
		s.Outcome,
		s.IsActive,r.TherapyName,
		s.ClassAcademicYearTermId
	from StudentTherapy s
	join Therapy_Lookup r on s.TherapyId = r.Id
	Where s.StudentId = @Id and s.IsDeleted = 0
End
GO


IF object_ID(N'[dbo].[sp_UpdateState]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateState]
GO


Create   Procedure [dbo].[sp_UpdateState]
(
    @Id int,
    @Name nvarchar(512) = NULL,
    @IsActive bit = NULL,
    @CountryId int = NULL,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    UPDATE State_LookUp 
    SET 
        Name = ISNULL(@Name, Name),
        IsActive = ISNULL(@IsActive, IsActive),
        CountryId = CASE WHEN @CountryId IS NULL THEN CountryId ELSE @CountryId END,
        UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
        UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
    WHERE 
        Id = @Id

    SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_GetActiveStudentBaseLineByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetActiveStudentBaseLineByStudentId]
GO
CREATE   proc [dbo].[sp_GetActiveStudentBaseLineByStudentId]  
(  
 @Id INT  
)  
AS   
BEGIN  
 DECLARE @RowId INT = (Select TOP 1 Id from StudentBaseLine where StudentId = @Id order by CreatedDate desc) 
 IF @RowId > 0
	Select TOP 1 sb.*, a.Id AS AcademicYearId, A.Name AS AcademicYear  from StudentBaseLine sb JOIN 
	ClassAcademicYearTerm cayt on cayt.Id = sb.ClassAcademicYearTermId
	JOIN AcademicYear a on cayt.AcademicYearId = a.Id
	where sb.Id = @RowId
 ELSE
	SELECT NULL
END
GO


IF object_ID(N'[dbo].[sp_GetStudentTerm]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentTerm]
GO
Create   Procedure [dbo].[sp_GetStudentTerm]
as
Begin
Select * from Student_Term Where IsActive = 1 and IsDeleted = 0
End
GO


IF object_ID(N'[dbo].[sp_UpdateShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateShortTermGoal]
GO
Create   Procedure [dbo].[sp_UpdateShortTermGoal]  
(  
 @Id int,  
 @LongTermGoalId int = NULL,  
 @Name nvarchar(512),  
 @Description nvarchar(max) =  NULL,  
 @MultiLanguageStr nvarchar(max)  = NULL,  
 @ExternalUrl nvarchar(512)  = NULL,  
 @FlashCardUrl nvarchar(512) =  NULL,  
 @DisplayOrder int,  
 @IsActive bit,  
 @UpdatedBy int,  
 @UpdatedDate datetime,  
 @CreatedBy int,  
 @CreatedDate datetime  
)  
as  
BEGIN  
Declare @AreaId int

Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping where LongTermGoalId = @LongTermGoalId

  UPDATE ShortTermGoal  
  SET LongTermGoalId = ISNULL(@LongTermGoalId, LongTermGoalId),  
  Name = ISNULL(@Name, LongTermGoalId),  
  Description = ISNULL(@Description, Description),  
  MultiLanguageStr = ISNULL(@MultiLanguageStr, MultiLanguageStr),  
  ExternalUrl = ISNULL(@ExternalUrl, ExternalUrl),  
  FlashCardUrl = ISNULL(@FlashCardUrl, FlashCardUrl),  
  AreaId = ISNULL(@AreaId, AreaId),  
  DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),  
  IsActive = ISNULL(@IsActive, IsActive),  
  UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),  
  UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)  
 WHERE Id = @Id  
 Select @Id  
END
GO


IF object_ID(N'[dbo].[sp_GetActiveLanguages]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetActiveLanguages]
GO
Create   Procedure [dbo].[sp_GetActiveLanguages]
  As
Begin
	Select 
		Id,
		Name,
		Code,
		LScript,
		DisplayOrder,
		IsActive
    From LanguageMaster Where IsActive = 1
End
GO


IF object_ID(N'[dbo].[sp_GetStudentTeacherName]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentTeacherName]
GO
Create   Procedure [dbo].[sp_GetStudentTeacherName]
(
    @Id int,
	@AcademicYear NVARCHAR(25),
	@Class NVARCHAR(512) = NULL,
	@Term NVARCHAR(25) = NULL
)
AS
BEGIN
    
	DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)

	INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
	Select sce.ClassAcademicYearTermId FROM StudentClassEnrolment sce 
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where sce.StudentId = @Id 
		   AND ay.Name = @AcademicYear and (ISNULL(@Term,'') = '' or t.Name = @Term)
	
	
	--SELECT * FROM @ClassAcademicYearTermIdTbl

	--Select STRING_AGG (e.Name,', ') AS csv  FROM Educator e 
	--		join EducatorClassEnrolment ece ON e.Id =  ece.EducatorId 
	--	  Where ece.ClassAcademicYearTermId in (select Id FROM @ClassAcademicYearTermIdTbl)

	SELECT 
        s.* ,
		(Select STRING_AGG (Name,', ') AS csv from( Select e.Name,e.id  FROM Educator e 
			join EducatorClassEnrolment ece ON e.Id =  ece.EducatorId 
		  Where ece.ClassAcademicYearTermId in (select Id FROM @ClassAcademicYearTermIdTbl) GROUP BY e.Id, e.name) ename
		) AS EducatorNme
    FROM 
        Student s
    WHERE 
        s.Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_UpdateSchool]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateSchool]
GO
Create   Procedure [dbo].[sp_UpdateSchool]
(
@Id int,
@Name nvarchar(512) = NULL,
@SchoolTypeId int = NULL,
@Phone nvarchar(20) = NULL,
@Address1 nvarchar(512) = NULL,
@Address2 nvarchar(512) = NULL,
@Locality int = NULL,
@CityId int = NULL,
@TalukId int = NULL,
@DistrictId int = NULL,
@StateId int = NULL,
@CountryId int = NULL,
@Pincode nvarchar(10) = NULL,
@StudentCount int = NULL,
@TeacherStudentRatio nvarchar(15) = NULL,
@TeacherCount int = NULL,
@ClassCount int = NULL,
@SchoolEmail nvarchar(512) = NULL,
@SchoolWebsite nvarchar(512) = NULL,
@IsActive bit = NULL,
@UpdatedBy int = NULL,
@UpdatedDate datetime = NULL,
@CreatedDate datetime = NULL,
@CreatedBy int = NULL
)
as
BEGIN
  -- Update School Data ---
	 Update School Set
	Name= ISNULL(@Name, Name),
	SchoolTypeId = ISNULL(@SchoolTypeId, SchoolTypeId),
	Phone = ISNULL(@Phone, Phone),
	Address1 = ISNULL(@Address1,Address1),
	Address2 = ISNULL(@Address2,Address2),
	Locality = ISNULL(@Locality,Locality),
	CityId = ISNULL(@CityId,CityId),
	TalukId = ISNULL(@TalukId,TalukId),
	DistrictId = ISNULL(@DistrictId,DistrictId),
	StateId = ISNULL(@StateId,StateId),
	CountryId = ISNULL(@CountryId,CountryId),
	Pincode = ISNULL(@Pincode,Pincode),
	StudentCount = ISNULL(@StudentCount,StudentCount),
	TeacherStudentRatio = ISNULL(@TeacherStudentRatio,TeacherStudentRatio),
	TeacherCount = ISNULL(@TeacherCount,TeacherCount),
	ClassCount = ISNULL(@ClassCount,ClassCount),
	SchoolEmail = ISNULL(@SchoolEmail,SchoolEmail),
	SchoolWebsite = ISNULL(@SchoolWebsite,SchoolWebsite),
	IsActive = ISNULL(@IsActive,IsActive),
	UpdatedBy = @UpdatedBy,
	UpdatedDate = @UpdatedDate
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAccessToken]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAccessToken]
GO

Create   Procedure [dbo].[sp_GetAccessToken]
	@UserId int
AS
	SELECT * FROM AccessTokens
		WHERE UserId = @UserId
GO


IF object_ID(N'[dbo].[sp_GetStudentsWithGoalsBySchoolIdForActivityTracker]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentsWithGoalsBySchoolIdForActivityTracker]
GO
Create   Procedure [dbo].[sp_GetStudentsWithGoalsBySchoolIdForActivityTracker]
(
	@SchoolId int = null,
    @Filter varchar(100) = null,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'asc',
	@Status bit = true
)
AS
BEGIN
	SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
    
    IF @Filter IS NULL
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	 SELECT 
        COUNT(*) OVER() AS TotalRecords,
        s.Id, 
		s.FirstName,
		s.LastName,
        s.SchoolId, 
        s.GenderId, 
		Case When s.GenderId = 1 Then 'Male'
			 When s.GenderId = 2 Then 'Female'
			 When s.GenderId = 3 Then 'Other'
		End As Gender,
        s.ClassId, 
        s.Aadhar, 
        s.Address1, 
        s.Address2, 
        s.Locality, 
        s.CityId, 
        s.TalukId, 
        s.DistrictId, 
        s.StateId, 
        s.CountryId, 
        s.Pincode, 
        s.BirthCertificateUrl, 
        s.DisabilityCertificateUrl, 
        s.UDIDURL, 
        s.IQReportUrl, 
        s.IsActive, 
        s.CreatedBy, 
        s.CreatedDate, 
        s.UpdatedBy, 
        s.UpdatedDate,
		c.ClassName,
		sc.Name as SchoolName,
		e.Name as EducatorNme
    FROM 
        Student s
		join Class c on c.Id = s.ClassId
		join School sc on sc.Id = s.SchoolId
		left join Educator e on e.Id = s.EducatorId 		
    WHERE 
	    (Select count(id) From Student_Goal Where StudentId = s.Id) > 0 And
	    (@SchoolId is null or s.SchoolId = @SchoolId) AND
	    IsNull(s.IsDeleted, 0) = 0  AND
		IsNull(s.IsActive, 1) = @Status AND		
        (@condition = '%%' OR
		s.FirstName LIKE @condition OR
        s.LastName LIKE @condition OR
        s.Aadhar LIKE @condition OR
        s.Address1 LIKE @condition OR
        s.Address2 LIKE @condition OR
        s.Locality LIKE @condition OR
        s.Pincode LIKE @condition OR
        s.BirthCertificateUrl LIKE @condition OR
        s.DisabilityCertificateUrl LIKE @condition OR
        s.UDIDURL LIKE @condition OR
        s.IQReportUrl LIKE @condition)
    ORDER BY 

        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN s.Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN s.Id END DESC,
		CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'asc' THEN s.FirstName END ASC,
        CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'desc' THEN s.FirstName END DESC,
	    CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'asc' THEN s.LastName END ASC,
        CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'desc' THEN s.LastName END DESC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'asc' THEN s.SchoolId END ASC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'desc' THEN s.SchoolId END DESC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'asc' THEN s.GenderId END ASC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'desc' THEN s.GenderId END DESC,
        CASE WHEN @SortBy = 'ClassId' AND @SortDirection = 'asc' THEN s.ClassId END ASC,
        CASE WHEN @SortBy = 'ClassId' AND @SortDirection = 'desc' THEN s.ClassId END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN s.IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN s.IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN s.CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN s.CreatedDate END DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_UpdateRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateRole]
GO
Create   Procedure [dbo].[sp_UpdateRole]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@RoleTypeId int = NULL,
	@IsSystemRole bit = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
  -- Update School Data ---
	 Update Role Set
	Name= ISNULL(@Name, Name),
	RoleTypeId= ISNULL(@RoleTypeId, RoleTypeId),
	IsSystemRole= ISNULL(@IsSystemRole, IsSystemRole),
	IsActive = ISNULL(@IsActive, IsActive),
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAcademicYears]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAcademicYears]
GO
--exec sp_GetAcademicYears null,null,null,null,null
Create   Procedure [dbo].[sp_GetAcademicYears]
(
@Filter varchar(100) = null,
@SchoolId int = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@Status bit = true
)
as
Begin
SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' + @Filter + '%'
End
 IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    select COUNT(*) OVER() AS TotalRecords,
	ay.*,
	t1.StartDate AS 'Term1StartDate',
	t1.EndDate  AS 'Term1EndDate',
	t2.StartDate AS 'Term2StartDate',
	t2.EndDate  AS 'Term2EndDate'
    from AcademicYear ay
	LEFT JOIN Term t1 ON t1.AcademicYearId = ay.Id AND t1.Name = 'Term 1'
	LEFT JOIN Term t2 ON t2.AcademicYearId = ay.Id AND t2.Name = 'Term 2'
    Where 
	(ISNULL(@SchoolId,0) = 0 OR ay.SchoolId = @SchoolId) AND
	IsNull(ay.IsDeleted, 0) = 0 AND
	IsNull(ay.IsActive, 1) = @Status AND
	ay.IsActive = 1 and (@condition = '%%' OR ay.Name Like  @condition OR 
          ay.Abbreviation Like @condition )
    ORDER BY 
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN ay.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN ay.Id END desc,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN ay.Name END,
	CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN ay.Name END desc,
	CASE WHEN @SortBy = 'Abbreviation' and @SortDirection = 'asc' THEN ay.Abbreviation END,
	CASE WHEN @SortBy = 'Abbreviation' and @SortDirection = 'desc' THEN ay.Abbreviation END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN ay.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN ay.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN ay.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN ay.CreatedDate END desc
    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GetStudentsForTermChange]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentsForTermChange]
GO
Create   Procedure [dbo].[sp_GetStudentsForTermChange]
(
	@SchoolId int = 0,
	@AcademicYearId int = 0,
	@ClassAcademicYearTermId int = 0,
    @ClassName varchar(256) = null
)
AS
BEGIN
    SET NOCOUNT ON;

	SELECT s.Id as 'StudentId', s.FirstName as 'StudentFirstName', s.LastName as 'StudentLastName' FROM Student s 
		JOIN StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId 
			Where 
			 cayt.AcademicYearId = @AcademicYearId AND cayt.Name = @ClassName
			 AND sce.ClassAcademicYearTermId = @ClassAcademicYearTermId
						and s.SchoolId= @SchoolId
						and s.IsActive = 1 and s.IsDeleted = 0
          
END
GO


IF object_ID(N'[dbo].[sp_UpdateQualification]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateQualification]
GO
Create   Procedure [dbo].[sp_UpdateQualification]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update Qualification_LookUp Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAcademicYearForReports]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAcademicYearForReports]
GO
Create   Procedure [dbo].[sp_GetAcademicYearForReports]
    @SchoolId INT = NULL,  -- Parameter to filter by SchoolId
    @UserId INT  -- Parameter to filter by UserId
AS
BEGIN
    DECLARE @currentUserEmail VARCHAR(1000);
    DECLARE @EducatorId INT;

    -- Get the current user's email
    SELECT @currentUserEmail = Email
    FROM AspNetUsers
    WHERE Id = @UserId;

    -- Get the EducatorId for the current user
    SELECT TOP 1 @EducatorId = e.Id
    FROM EducatorClassEnrolment ece
    JOIN Educator e ON ece.EducatorId = e.Id
    JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
    WHERE e.Email = @currentUserEmail
        AND cayt.IsActive = 1
        AND ISNULL(cayt.IsDeleted, 0) = 0;

    -- Main query logic
    IF @EducatorId > 0
    BEGIN
        -- Educator-specific logic
        SELECT DISTINCT
            MIN(ay.Id),
            ay.Name
        FROM
            dbo.ClassAcademicYearTerm cayt
        INNER JOIN
            dbo.AcademicYear ay ON cayt.AcademicYearId = ay.Id
        WHERE
            cayt.SchoolId = @SchoolId
            AND cayt.IsActive = 1
            AND cayt.IsDeleted = 0
            AND ay.IsDeleted = 0
		GROUP BY ay.Name
        ORDER BY
            ay.Name;
    END
    ELSE 
    BEGIN
        IF @SchoolId IS NULL OR @SchoolId = 0
        BEGIN
            -- Query when SchoolId is null or 0
            SELECT DISTINCT
                MIN(ay.Id),
                ay.Name
            FROM
                dbo.AcademicYear ay
            WHERE
                ay.IsActive = 1
                AND ISNULL(ay.IsDeleted, 0) = 0
			GROUP BY ay.Name
            ORDER BY 
                ay.Name;
        END
        ELSE
        BEGIN
            -- Original query if SchoolId is provided
            SELECT DISTINCT
                MIN(ay.Id),
                ay.Name
            FROM
                dbo.ClassAcademicYearTerm cayt
            INNER JOIN
                dbo.AcademicYear ay ON cayt.AcademicYearId = ay.Id
            WHERE
                cayt.SchoolId = @SchoolId
                AND cayt.IsActive = 1
                AND cayt.IsDeleted = 0
                AND ay.IsDeleted = 0
			GROUP BY ay.Name
            ORDER BY
                ay.Name;
        END
    END
END;
GO


IF object_ID(N'[dbo].[sp_GetStudentsForPromotion]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentsForPromotion]
GO
Create   Procedure [dbo].[sp_GetStudentsForPromotion]
(
	@SchoolId int = 0,
	@AcademicYearId int = 0,
	@ClassAcademicYearTermId int = 0,
    @ClassName varchar(256) = null
)
AS
BEGIN
    SET NOCOUNT ON;

	SELECT s.Id as 'StudentId', s.FirstName as 'StudentFirstName', s.LastName as 'StudentLastName' FROM Student s 
		JOIN StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId 
			Where 
			 cayt.AcademicYearId = @AcademicYearId AND cayt.Name = @ClassName
						and s.SchoolId= @SchoolId
						and s.IsActive = 1 and s.IsDeleted = 0

          
END
GO


IF object_ID(N'[dbo].[sp_UpdatePtmDetails]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdatePtmDetails]
GO
Create   Procedure [dbo].[sp_UpdatePtmDetails]
(
    @Id int,
	@StudentId int,
	@MeetingDate date,
	@AcademicYear nvarchar(20),
	@ClassAcademicYearTermId int = NULL,
	@DiscussionSummary nvarchar(max),
	@BehaviouralObservation nvarchar(max),
	@Challenges nvarchar(max),
	@TeachersFeedback nvarchar(max),
	@ParentFeedback nvarchar(max),
	@DiscussionPoints  dbo.PTMListValueTable READONLY,
	@TeachersAttended dbo.PTMListValueTable READONLY,
	@ParentsAttended dbo.PTMListValueTable READONLY,	
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
As
Begin
 Delete From PTMDiscussionPoints Where MeetingId = @Id;
 Delete From PTMParentAttendees Where MeetingId = @Id;
 Delete From PTMSchoolAttendees Where MeetingId = @Id;
 Update PTMDetails 
	Set	
		MeetingDate = @MeetingDate,
		AcademicYear = @AcademicYear,
		DiscussionSummary = @DiscussionSummary,
		BehaviouralObservation = @BehaviouralObservation,
		Challenges = @Challenges,
		TeachersFeedback = @TeachersFeedback,
		ParentFeedback = @ParentFeedback,		
		UpdatedBy = @UpdatedBy,
		UpdatedDate	 = @UpdatedDate
	Where Id = @Id;

   Insert Into PTMSchoolAttendees(MeetingId,TeacherId)
	 Select 
	 @Id,
	 Id
	 From @TeachersAttended;

  
  Insert Into PTMParentAttendees(MeetingId,FamilyId)
	 Select 
	 @Id,
	 Id
	 From @ParentsAttended;

 
  Insert Into PTMDiscussionPoints(MeetingId,DiscussionId)
	 Select 
	 @Id,
	 Id
	 From @DiscussionPoints;

  Select @Id;
End
GO


IF object_ID(N'[dbo].[sp_GetAcademicYearClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAcademicYearClasses]
GO
Create   Procedure [dbo].[sp_GetAcademicYearClasses]
(
@SchoolId int,
@AcademicYearId int
)
as

Begin



select *
from (select  COUNT(*) OVER() AS TotalRecords, cayt.Id
	  ,cayt.[Name]
      ,cayt.[NiepidClassId]
      ,cayt.[TermId]
      ,cayt.[AcademicYearId]
      ,cayt.[SchoolId]
      ,cayt.[IsActive]
      ,cayt.[CreatedBy]
      ,cayt.[CreatedDate]
      ,cayt.[UpdatedBy]
      ,cayt.[UpdatedDate]
      ,cayt.[IsDeleted]
	  ,RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId
from ClassAcademicYearTerm cayt
where cayt.SchoolId = @SchoolId AND cayt.AcademicYearId = @AcademicYearId AND IsNull(cayt.IsDeleted, 0) = 0 
)t
where 
    RankId = 1


End
GO


IF object_ID(N'[dbo].[sp_GetStudentsBySchoolId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentsBySchoolId]
GO
Create   Procedure [dbo].[sp_GetStudentsBySchoolId]
(
@Id int
)
as

Begin
 SELECT 
        COUNT(*) OVER() AS TotalRecords,
        s.Id, 
		s.FirstName,
		s.LastName,
        s.SchoolId, 
        s.GenderId, 
		s.DOB,
		s.GRNo,
        s.ClassId, 
        s.Aadhar, 
        s.Address1, 
        s.Address2, 
        s.Locality, 
        s.CityId, 
        s.TalukId, 
        s.DistrictId, 
        s.StateId, 
        s.CountryId, 
        s.Pincode, 
        s.BirthCertificateUrl, 
        s.DisabilityCertificateUrl, 
        s.UDIDURL, 
        s.IQReportUrl, 
        s.IsActive, 
        s.CreatedBy, 
        s.CreatedDate, 
        s.UpdatedBy, 
        s.UpdatedDate,
		c.ClassName,
		sc.Name as SchoolName,
		e.Name as EducatorNme
    FROM 
        Student s
		join Class c on c.Id = s.ClassId
		join School sc on sc.Id = s.SchoolId
		join Educator e on e.Id = s.EducatorId 
    WHERE 
	    IsNull(s.IsDeleted, 0) = 0  AND
		s.SchoolId = @Id
End
GO


IF object_ID(N'[dbo].[sp_UpdatePromptTypes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdatePromptTypes]
GO
Create   Procedure [dbo].[sp_UpdatePromptTypes]
	
	@Id int,
	@Name nvarchar(200),
	@ShortName nvarchar(100),
	@DisplayOrder int,
	@IsActive bit,
	@UpdatedBy int,
	@UpdatedDate datetime
AS
BEGIN
	Update PromptTypes SET 
	Name = @Name,
	ShortName = @ShortName,
	DisplayOrder =@DisplayOrder,
	IsActive = @IsActive,
	UpdatedBy = @UpdatedBy,
	UpdatedDate = GETDATE()
	WHERE Id = @Id
	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAcademicYearById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAcademicYearById]
GO
CREATE   Procedure [dbo].[sp_GetAcademicYearById]
(
@Id int
)
as
Begin

select ay.* From AcademicYear ay
Where ay.IsActive = 1 and ay.Id = @Id
End
GO


IF object_ID(N'[dbo].[sp_GetStudentsAndParents]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentsAndParents]
GO

Create   Procedure [dbo].[sp_GetStudentsAndParents]
(
    @Filter VARCHAR(100) = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 25,
    @SortBy VARCHAR(20) = 'ParentId', 
    @SortDirection VARCHAR(10) = 'asc',
    @Status BIT = 1,
	@SchoolId int = 0,
	@CurrentUserId int = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    -- Declare the filter condition
    DECLARE @condition VARCHAR(1000)
	DECLARE @currentUserEmail varchar(1000)
	DECLARE @classIds TABLE(Id int)

    IF (@Filter IS NULL)
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END

    -- Set default values for pagination if null
    IF @PageNumber IS NULL SET @PageNumber = 1;
    IF @PageSize IS NULL SET @PageSize = 25;


	--Check if user is teacher then apply class filter assigned to the teacher
	IF (ISNULL(@CurrentUserId, 0) != 0 AND EXISTS(SELECT 1 FROM UserRoles Where UserId = @CurrentUserId AND RoleId = 3))
	BEGIN
		SELECT @currentUserEmail = Email From AspNetUsers Where Id = @CurrentUserId
		--Insert INTO @classIds Select ClassId FROM Class_Teacher_Mapping ctm 
		--		JOIN Educator e on ctm.TeacherId = e.Id 
		--		JOIN Class c on ctm.ClassId = c.Id
		--				Where e.Email = @currentUserEmail 
		--				AND c.IsActive = 1 and ISNULL(c.IsDeleted,0) = 0

		Insert INTO @classIds Select ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
				JOIN Educator e on ece.EducatorId = e.Id 
				JOIN ClassAcademicYearTerm cayt on ece.ClassAcademicYearTermId = cayt.Id
						Where e.Email = @currentUserEmail 
						AND cayt.IsActive = 1 and ISNULL(cayt.IsDeleted,0) = 0
	END

	PRINT @currentUserEmail;


    -- Query to fetch parent and student details with pagination and sorting
    WITH ParentStudentCTE AS (
    SELECT 
        F.Id AS ParentId,
        F.ParentTypeId,
        CASE 
            WHEN F.ParentTypeId = 1 THEN 'Father'
            WHEN F.ParentTypeId = 2 THEN 'Mother'
            WHEN F.ParentTypeId = 3 THEN 'Guardian'
        END AS ParentRole,
        F.ParentFirstName + ' ' + F.ParentLastName AS ParentName,
        F.Phone AS ParentPhone,
        F.Email AS ParentEmail,
        F.IsActive AS ParentIsActive,
        F.IsDeleted AS ParentIsDeleted,
        F.AadharNumber AS ParentAadharNumber,
        STRING_AGG(S.FirstName + ' ' + S.LastName, ', ') AS StudentNames,
        STRING_AGG(CAST(S.Id AS VARCHAR), ', ') AS StudentIds,
        STRING_AGG(CONVERT(VARCHAR, S.DOB, 23), ', ') AS StudentDOBs,
        STRING_AGG(S.Aadhar, ', ') AS StudentAadharNumbers,
        COUNT(S.Id) AS NumberOfStudents,
        MIN(S.Id) AS MinStudentId  -- Compute the minimum StudentId for ordering
    FROM 
        [dbo].[Family_Student_Mapping] FSM
    JOIN 
        [dbo].[Family] F ON FSM.FamilyId = F.Id
    JOIN 
        [dbo].[Student] S ON FSM.StudentId = S.Id
	left join StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
    WHERE 
        F.IsDeleted = 0 AND
		F.EmergencyContact = 0
        AND S.IsDeleted = 0 
		AND S.IsActive = 1
		 AND FSM.IsDeleted = 0 
        AND (F.IsActive = @Status OR @Status IS NULL) AND
		(IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) AND
		(IsNULL(@currentUserEmail, '') = '' OR sce.ClassAcademicYearTermId IN (Select Id from @classIds))
       
    GROUP BY 
        F.Id, F.ParentTypeId, F.ParentFirstName, F.ParentLastName, F.Phone, F.Email, F.IsActive, F.IsDeleted, F.AadharNumber
)
SELECT 
    COUNT(*) OVER() AS TotalRecords,
    ParentId,
    ParentTypeId,
    ParentRole,
    ParentName,
    ParentPhone,
    ParentEmail,
    ParentIsActive,
    ParentIsDeleted,
    ParentAadharNumber,
    StudentNames,
    StudentIds,
    StudentDOBs,
    StudentAadharNumbers,
    NumberOfStudents
FROM 
    ParentStudentCTE
	where   (@condition = '%%' OR 
             ParentName LIKE @condition  
            )
ORDER BY 
    MinStudentId,  -- Primary ordering by StudentId to group parents of the same student
   CASE 
        WHEN @SortBy = 'ParentName' AND @SortDirection = 'asc' THEN ParentName 
        ELSE NULL
    END ASC,
    CASE 
        WHEN @SortBy = 'ParentName' AND @SortDirection = 'desc' THEN ParentName 
        ELSE NULL
    END DESC,
    ParentName  -- Fallback ordering by ParentName if no sort criteria is specified
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;

END
GO


IF object_ID(N'[dbo].[sp_UpdateOccupation]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateOccupation]
GO
Create   Procedure [dbo].[sp_UpdateOccupation]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update OccupationMaster Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetAcademicYearAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAcademicYearAuditLog]
GO
Create   Procedure [dbo].[sp_GetAcademicYearAuditLog]
(
    @Id int NULL
)
AS
BEGIN
    Select
        ahy.Id,
		ahy.ParentId,
        ahy.AcademicYearId,
        ahy.Name As AcademicYear,
        ahy.Abbreviation,
        ahy.IsCurrentActive,
        ahy.StartDate,
        ahy.EndDate,
        s.Name As SchoolName,
        ahy.IsActive,
        ahy.CreatedBy,
        ahy.CreatedDate,
        au.FirstName + ' ' + au.LastName As UpdatedBy,
        ahy.UpdatedDate,
        ahy.IsDeleted,
        ahy.Activity,
        ahy.HistoryCreatedDate,
        ahy.HistoryUpdatedBy
    From AcademicYearHistory ahy
    Join School s on ahy.SchoolId = s.Id
    Left Join AspNetUsers au on ahy.UpdatedBy = au.Id
    Where IsNull(@Id, 0) = 0 Or ahy.AcademicYearId = @Id
    Order By ahy.Id Asc;
END
GO


IF object_ID(N'[dbo].[sp_GetStudents]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudents]
GO
Create   Procedure [dbo].[sp_GetStudents]
(
    @Filter varchar(100) = null,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'asc',
	@Status bit = true,
	@SchoolId int = 0,
	@CurrentUserId int = 0
)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
	DECLARE @currentUserEmail varchar(1000)
	DECLARE @classIds TABLE(Id int)
    
    IF @Filter IS NULL
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' +Trim(@Filter) + '%'
    END
    
    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	--Check if user is teacher then apply class filter assigned to the teacher
	IF (ISNULL(@CurrentUserId, 0) != 0 AND EXISTS(SELECT 1 FROM UserRoles Where UserId = @CurrentUserId AND RoleId = 3))
	BEGIN
		SELECT @currentUserEmail = Email From AspNetUsers Where Id = @CurrentUserId
		--Insert INTO @classIds Select ClassId FROM Class_Teacher_Mapping ctm 
		--		JOIN Educator e on ctm.TeacherId = e.Id 
		--		JOIN Class c on ctm.ClassId = c.Id
		--				Where e.Email = @currentUserEmail 
		--				AND c.IsActive = 1 and ISNULL(c.IsDeleted,0) = 0

		Insert INTO @classIds Select ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
				JOIN Educator e on ece.EducatorId = e.Id 
				JOIN ClassAcademicYearTerm cayt on ece.ClassAcademicYearTermId = cayt.Id
						Where e.Email = @currentUserEmail 
						AND cayt.IsActive = 1 and ISNULL(cayt.IsDeleted,0) = 0
	END

	PRINT @currentUserEmail
    
    SELECT 
        COUNT(*) OVER() AS TotalRecords,
        s.Id, 
		s.FirstName,
		s.LastName,
        s.SchoolId, 
        s.GenderId, 
		s.DOB,
		s.GRNo,
        --s.ClassId, 
        s.Aadhar, 
        s.Address1, 
        s.Address2, 
        s.Locality, 
        s.CityId, 
        s.TalukId, 
        s.DistrictId, 
        s.StateId, 
        s.CountryId, 
        s.Pincode, 
        s.BirthCertificateUrl, 
        s.DisabilityCertificateUrl, 
        s.UDIDURL, 
        s.IQReportUrl, 
        s.IsActive, 
        s.CreatedBy, 
        s.CreatedDate, 
        s.UpdatedBy, 
        s.UpdatedDate,
		--c.ClassName,
		cayt.Name AS 'ClassName',
		cayt.Id AS 'ClassAcademicYearTermId',
		sc.Name as SchoolName,
		e.Name as EducatorNme,
		s.IsProfileCompleted
    FROM 
        Student s
		--join Class c on c.Id = s.ClassId
		join School sc on sc.Id = s.SchoolId
		left join Educator e on e.Id = s.EducatorId 
		left join StudentClassEnrolment sce on sce.StudentId = s.Id AND sce.IsCurrentActive = 1
		left join ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
    WHERE 
	    IsNull(s.IsDeleted, 0) = 0  AND
		IsNull(s.IsActive, 1) = @Status AND
		(IsNULL(@SchoolId, 0) = 0 OR s.SchoolId = @SchoolId) AND
		(IsNULL(@currentUserEmail, '') = '' OR sce.ClassAcademicYearTermId IN (Select Id from @classIds)) AND
        (@condition = '%%' OR
		s.FirstName LIKE @condition OR
        s.LastName LIKE @condition OR
		Replace(CONCAT(s.FirstName, s.LastName),' ','') Like Replace(@condition,' ','') OR
        --s.Aadhar LIKE @condition OR
        --s.Address1 LIKE @condition OR
        --s.Address2 LIKE @condition OR
        --s.Locality LIKE @condition OR
        s.Pincode LIKE @condition OR
        --s.BirthCertificateUrl LIKE @condition OR
        --s.DisabilityCertificateUrl LIKE @condition OR
        --s.UDIDURL LIKE @condition OR
        --s.IQReportUrl LIKE @condition OR
		s.GRNo Like @condition OR
		sc.Name LIKE @condition OR
		cayt.Name LIKE @condition)
		
    ORDER BY 

        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN s.Id END ASC,
        CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN s.Id END DESC,
		  CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'asc' THEN s.FirstName END ASC,
        CASE WHEN @SortBy = 'FirstName' AND @SortDirection = 'desc' THEN s.FirstName END DESC,
		  CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'asc' THEN s.LastName END ASC,
        CASE WHEN @SortBy = 'LastName' AND @SortDirection = 'desc' THEN s.LastName END DESC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'asc' THEN s.SchoolId END ASC,
        CASE WHEN @SortBy = 'SchoolId' AND @SortDirection = 'desc' THEN s.SchoolId END DESC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'asc' THEN s.GenderId END ASC,
        CASE WHEN @SortBy = 'GenderId' AND @SortDirection = 'desc' THEN s.GenderId END DESC,
        CASE WHEN @SortBy = 'ClassName' AND @SortDirection = 'asc' THEN cayt.Name END ASC,
        CASE WHEN @SortBy = 'ClassName' AND @SortDirection = 'desc' THEN cayt.Name END DESC,
		CASE WHEN @SortBy = 'IsProfileCompleted' AND @SortDirection = 'asc' THEN s.IsProfileCompleted END ASC,
        CASE WHEN @SortBy = 'IsProfileCompleted' AND @SortDirection = 'desc' THEN s.IsProfileCompleted END DESC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN s.IsActive END ASC,
        CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN s.IsActive END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN s.CreatedDate END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN s.CreatedDate END DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_UpdateNiepidClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateNiepidClass]
GO
Create   Procedure [dbo].[sp_UpdateNiepidClass]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update NiepidClass Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_EmailActivation]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_EmailActivation]
GO
Create   Procedure [dbo].[sp_EmailActivation]
(
@UserName nvarchar(256)
)
as
Begin

Update AspNetUsers Set EmailConfirmed = 1, IsActive=1, IsDeleted = 0 Where UserName = @UserName;
Select Id from AspNetUsers where UserName = @UserName;
Update Educator Set IsActive = 1, IsDeleted = 0 Where Email = @UserName;
End
GO


IF object_ID(N'[dbo].[sp_GetStudentMedicalDocsByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentMedicalDocsByStudentId]
GO

Create   Procedure [dbo].[sp_GetStudentMedicalDocsByStudentId] (@Id INT)

AS

BEGIN
  SELECT
    smd.Id
   ,smd.StudentId
   ,smd.DocumentTypeId
   ,smd.DocumentDate
   ,smd.DocumentUrl
   ,smd.IsActive
   ,smd.CreatedBy
   ,smd.CreatedDate
   ,smd.UpdatedBy
   ,smd.IsDeleted
   ,smd.DocumentName
   ,s.Aadhar
   ,s.UDIDURL
   ,s.AcademicYear
   ,s.DisabilityTypeId
   ,s.ClassId
   ,s.EducatorId
  FROM Student_Medical_Documents smd
  JOIN Student s
    ON s.Id = smd.StudentId
  WHERE StudentId = @Id
END
GO


IF object_ID(N'[dbo].[sp_UpdateLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateLongTermGoal]
GO
Create   Procedure [dbo].[sp_UpdateLongTermGoal]
(
	@Id int,
	@Name nvarchar(512)  = NULL,
	--@Description nvarchar(max)  = NULL,
	--@MultiLanguageStr nvarchar(max)  = NULL,
	@DisplayOrder int  = NULL,
	@IsActive bit  = NULL,
	@CreatedBy int,	
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime,
	@AreaIds nvarchar(512)
)
as
BEGIN
	 UPDATE LongTermGoal
		SET Name = ISNULL(@Name, @Name),
		--Description = ISNULL(@Description, Description),
		--MultiLanguageStr = ISNULL(@MultiLanguageStr, MultiLanguageStr),
		DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
		IsActive = ISNULL(@IsActive, IsActive),
		UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
		UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	 WHERE Id = @Id

	 DELETE FROM LongtermGoal_Area_Mapping
	 WHERE LongTermGoalId = @Id;

	 SELECT value into #temp1 FROM STRING_SPLIT(@AreaIds, ',');
	 Insert Into LongtermGoal_Area_Mapping(LongTermGoalId,AreaId,DisplayOrder,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
	 Select 
	 @Id,
	 value,
	 @DisplayOrder,
	 @UpdatedBy,
	 GETDATE(),
	 @UpdatedBy,
	 GETDATE(),
	 0
	 From #temp1;

	 SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteUser]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteUser]
GO

Create   Procedure [dbo].[sp_DeleteUser]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE AspNetUsers
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE AspNetUsers
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentMedicalDocsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentMedicalDocsById]
GO
Create   Procedure [dbo].[sp_GetStudentMedicalDocsById]
(
@Id int
)

as

Begin
Select * from Student_Medical_Documents where Id = Id
End
GO


IF object_ID(N'[dbo].[sp_UpdateGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateGoalTasks]
GO
Create   Procedure [dbo].[sp_UpdateGoalTasks]  
(  
@Id int,  
@ShortTermGoalId int = NULL,  
@Name nvarchar(512) = NULL,  
@Description nvarchar(max) = NULL,  
@MultiLanguageStr nvarchar(max) = NULL,  
@DisplayOrder int = NULL,  
@IsActive bit = NULL,  
@CreatedBy int = NULL,  
@CreatedDate datetime = NULL,  
@UpdatedBy int,  
@UpdatedDate datetime  
)  
AS  
BEGIN  

Declare @LongTermId int, @AreaId int
Select Top 1 @LongTermId = LongTermGoalId from  ShortTermGoal Where Id = @ShortTermGoalId
Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping Where LongTermGoalId = @LongTermId

    Update GoalTask Set   
 Name = ISNULL(@Name,Name),  
 Description = ISNULL(@Description,Description),  
 MultiLanguageStr = ISNULL(@MultiLanguageStr,MultiLanguageStr),  
 DisplayOrder = ISNULL(@DisplayOrder,DisplayOrder),  
 IsActive = ISNULL(@IsActive,IsActive),  
 UpdatedBy = @UpdatedBy,  
 UpdatedDate = GETDATE(),  
 LongTermGoalId = @LongTermId,
 ShortTermGoalId = ISNULL(@ShortTermGoalId,ShortTermGoalId),
 AreaId = @AreaId
 Where Id = @Id  
  
 Select @Id  
  
END
GO


IF object_ID(N'[dbo].[sp_DeleteTaluk]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteTaluk]
GO


-- Create Stored Procedure for Deleting Taluk
Create   Procedure [dbo].[sp_DeleteTaluk]
(
    @Id int
)
AS
BEGIN
    -- Mark the Taluk as Deleted
    UPDATE Taluk_LookUp 
    SET IsDeleted = 1 
    WHERE Id = @Id;
    
    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentListForReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentListForReport]
GO
Create   Procedure [dbo].[sp_GetStudentListForReport]
(
 @AcademicYear nvarchar(256),
 @SchoolId int = 0,
 @ClassId int =0
)
As
Begin
	Select Distinct SH.StudentId As Id, (SH.FirstName+' '+SH.LastName) As [Name]
    From StudentHistory SH 
	Where 
	 (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
	 And  SH.SchoolId = @SchoolId
	 And (@ClassId = 0 Or SH.ClassId =  @ClassId)
	 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0
End
GO


IF object_ID(N'[dbo].[sp_UpdateFamily]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateFamily]
GO
Create   Procedure [dbo].[sp_UpdateFamily]
(
    @Id int = NULL,
	@StudentId int = NULL,
	@ParentTypeId int = NULL,
	@ParentFirstName nvarchar(512) = NULL,
	@ParentLastName nvarchar(512) = NULL,
	@Address1 nvarchar(512) = NULL,
	@Address2 nvarchar(512) = NULL,
	@Locality int = NULL,
	@CityId int = NULL,
	@TalukId int = NULL,
	@DistrictId int = NULL,
	@StateId int = NULL,
	@CountryId int = NULL,
	@Pincode nvarchar(10) = NULL,
	@Phone nvarchar(20) = NULL,
	@Email nvarchar(512) = NULL,
	@NumberOfSiblings int = NULL,
	@QualificationId int = NULL,
	@IncomeTypeId int = NULL,
	@OccupationId int = NULL,
	@AadharNumber nvarchar(512) = NULL,
	@CommunicationType int = NULL,
	@KYCCompleted bit = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int = NULL,
	@UpdatedDate datetime = NULL,
	@EmergencyContact bit = Null,
	@IsIEPAccess bit = NULL,
	@FamilyMedicalHistory nvarchar(max) = NULL,
	@RelationName nvarchar(20) = NULL,
	@SingleParent bit = NULL,
	@AadharFrontUrl nvarchar(512) = NULL,
	@AadharBackUrl nvarchar(512) = NULL
)
as
BEGIN
  -- Update Family Data ---
	Update Family Set
	StudentId = ISNULL(@StudentId, StudentId),
	ParentTypeId = ISNULL(@ParentTypeId, ParentTypeId),
	ParentFirstName = ISNULL(@ParentFirstName, ParentFirstName),
	ParentLastName = ISNULL(@ParentLastName, ParentLastName),
	Address1 = ISNULL(@Address1, Address1),
	Address2 = ISNULL(@Address2, Address2),
	Locality = ISNULL(@Locality, Locality),
	CityId = ISNULL(@CityId, CityId),
	TalukId = ISNULL(@TalukId,TalukId),
	DistrictId = ISNULL(@DistrictId,DistrictId),
	StateId = ISNULL(@StateId,StateId),
	CountryId = ISNULL(@CountryId,CountryId),
	Pincode = ISNULL(@Pincode,Pincode),
	Phone = ISNULL(@Phone,Phone),
	Email = ISNULL(@Email,Email),
	NumberOfSiblings = ISNULL(@NumberOfSiblings,NumberOfSiblings),
	QualificationId = ISNULL(@QualificationId,QualificationId),
	IncomeTypeId = ISNULL(@IncomeTypeId,IncomeTypeId),
	OccupationId = ISNULL(@OccupationId,OccupationId),
	AadharNumber = ISNULL(@AadharNumber,AadharNumber),
	CommunicationType = ISNULL(@CommunicationType,CommunicationType),
	KYCCompleted = ISNULL(@KYCCompleted,KYCCompleted),
	UpdatedBy = @UpdatedBy,
	UpdatedDate = @UpdatedDate,
	EmergencyContact = ISNull(@EmergencyContact, EmergencyContact),
	IsIEPAccess = ISNULL(@IsIEPAccess, IsIEPAccess),
	FamilyMedicalHistory = ISNULL(@FamilyMedicalHistory, FamilyMedicalHistory),
	SingleParent = ISNULL(@SingleParent, SingleParent),
	AadharFrontUrl = ISNULL(@AadharFrontUrl, AadharFrontUrl),
	AadharBackUrl = ISNULL(@AadharBackUrl, AadharBackUrl)
	Where Id = @Id


	IF NOT EXISTS(Select 1 FROM Family_Student_Mapping Where FamilyId=@Id AND StudentId = @StudentId)
	BEGIN
		INSERT INTO [dbo].[Family_Student_Mapping]
           ([FamilyId]
           ,[StudentId]
           ,[IsActive]
           ,[CreatedBy]
           ,[CreatedDate]
           ,[UpdatedBy]
           ,[UpdatedDate]
           ,[IsDeleted])
     VALUES
           (@Id
           ,@StudentId
           ,1
           ,@UpdatedBy
           ,GETDATE()
           ,@UpdatedBy
           ,GETDATE()
           ,0)
	END


	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentTherapy]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentTherapy]
GO

Create   Procedure [dbo].[sp_DeleteStudentTherapy]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE StudentTherapy
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE StudentTherapy
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentInterventionCountForPreviousTermVsCurrentTerm]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentInterventionCountForPreviousTermVsCurrentTerm]
GO

Create   Procedure [dbo].[sp_GetStudentInterventionCountForPreviousTermVsCurrentTerm]
(
    @StudentId INT
)
AS
BEGIN
    DECLARE @CurrentTermId INT, @CurrentTermName NVARCHAR(512), @CurrentAcademicYearName NVARCHAR(512);
    DECLARE @PreviousTermId INT, @PreviousTermName NVARCHAR(512), @PreviousAcademicYearName NVARCHAR(512);
    DECLARE @PreviousTermInterventionCount INT;
    DECLARE @CurrentTermInterventionCount INT;

    -- Get the current active term details
    SELECT TOP 1 
        @CurrentTermId = cayt.TermId, 
        @CurrentTermName = t.Name, 
        @CurrentAcademicYearName = ay.Name
    FROM 
        StudentClassEnrolment sce
    JOIN 
        ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
    JOIN 
        Term t ON cayt.TermId = t.Id
    JOIN 
        AcademicYear ay ON cayt.AcademicYearId = ay.Id
    WHERE 
        sce.StudentId = @StudentId AND sce.IsCurrentActive = 1;

	-- Get the prevous term ID and name
	SELECT 
		@PreviousTermId = previous_t.Id, 
        @PreviousTermName = previous_t.Name, 
        @PreviousAcademicYearName = previous_ay.Name
	FROM 
		StudentClassEnrolment current_sce
	JOIN 
		ClassAcademicYearTerm current_cayt ON current_sce.ClassAcademicYearTermId = current_cayt.Id
	JOIN 
		Term current_t ON current_cayt.TermId = current_t.Id
	JOIN 
		AcademicYear current_ay ON current_cayt.AcademicYearId = current_ay.Id
	JOIN 
		StudentClassEnrolment previous_sce ON current_sce.StudentId = previous_sce.StudentId
	JOIN 
		ClassAcademicYearTerm previous_cayt ON previous_sce.ClassAcademicYearTermId = previous_cayt.Id
	JOIN 
		Term previous_t ON previous_cayt.TermId = previous_t.Id
	JOIN 
		AcademicYear previous_ay ON previous_cayt.AcademicYearId = previous_ay.Id
	WHERE 
		current_sce.StudentId = @StudentId 
		AND current_sce.IsCurrentActive = 1
		AND previous_sce.CreatedDate = (
			SELECT MAX(sce.CreatedDate)
			FROM StudentClassEnrolment sce
			WHERE sce.StudentId = current_sce.StudentId
				AND sce.CreatedDate < current_sce.CreatedDate
		)
	ORDER BY 
		previous_sce.CreatedDate;

    -- Count interventions for the previous term
    SELECT @PreviousTermInterventionCount = COUNT(*)
    FROM StudentIntervention si
	JOIN ClassAcademicYearTerm cayt on cayt.Id = si.ClassAcademicYearTermId
    WHERE si.StudentId = @StudentId 
	AND cayt.TermId = @PreviousTermId AND ISNULL(si.IsDeleted, 0) = 0;

    -- Count interventions for the current term
    SELECT @CurrentTermInterventionCount = COUNT(*)
    FROM StudentIntervention si
	JOIN ClassAcademicYearTerm cayt on cayt.Id = si.ClassAcademicYearTermId
    WHERE si.StudentId = @StudentId 
	AND cayt.TermId = @CurrentTermId AND ISNULL(si.IsDeleted, 0) = 0;

    -- Return the result
    SELECT 
        'Previous Term Interventions<br/>(' + @PreviousAcademicYearName + '-' + @PreviousTermName + '): ' + CAST(@PreviousTermInterventionCount AS VARCHAR) + 
        '<br/> vs <br/>' + 'Current Term Interventions<br/>(' + @CurrentAcademicYearName + '-' + @CurrentTermName + '): ' + CAST(@CurrentTermInterventionCount AS VARCHAR) AS InterventionCounts;
END
GO


IF object_ID(N'[dbo].[sp_UpdateDistrict]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateDistrict]
GO


-- Create Stored Procedure for Updating District
Create   Procedure [dbo].[sp_UpdateDistrict]
(
    @Id int,
    @Name nvarchar(512) = NULL,
    --@CityId int = NULL,
    @IsActive bit = NULL,
	@CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    UPDATE District_LookUp 
    SET 
        Name = ISNULL(@Name, Name),
        --CityId = ISNULL(@CityId, CityId),
        IsActive = ISNULL(@IsActive, IsActive),
        UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
        UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
    WHERE 
        Id = @Id

    SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentMedicalDataByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentMedicalDataByStudentId]
GO

Create   Procedure [dbo].[sp_DeleteStudentMedicalDataByStudentId]
(
    @StudentId int
)
AS
BEGIN
	  DELETE FROM Student_Medical_Documents where StudentId = @StudentId
END
GO


IF object_ID(N'[dbo].[sp_GetStudentInterventionByStudentAndDate]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentInterventionByStudentAndDate]
GO
Create   Procedure [dbo].[sp_GetStudentInterventionByStudentAndDate]
(
	@StudentId int,
	@InterventionDate datetime
)
as
Begin
	Select 
		SI.Id,
		SI.StudentId,
		SI.InterventionDate,
		SI.OutCome
	From StudentIntervention SI
	join Student s on SI.StudentId = s.Id
			and SI.AcademicYear = s.AcademicYear
	Where 
	 SI.StudentId= @StudentId
		

End
GO


IF object_ID(N'[dbo].[sp_UpdateDisabilityType]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateDisabilityType]
GO
Create   Procedure [dbo].[sp_UpdateDisabilityType]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update DisabilityType Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentIntervention]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentIntervention]
GO
Create   Procedure [dbo].[sp_DeleteStudentIntervention]
(
	@Id int	
)
as
Begin

	Update StudentIntervention Set
		IsDeleted = 1,		
		UpdatedDate = GETDATE()
	Where Id = @Id
	Select @Id
End
GO


IF object_ID(N'[dbo].[sp_GetStudentInterventionById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentInterventionById]
GO
Create   Procedure [dbo].[sp_GetStudentInterventionById]
(
	@Id int
)
as
Begin
	Select 
		SI.Id,
		SI.StudentId,
		SI.InterventionDate,
		SI.OutCome
	From StudentIntervention SI
	Where SI.IsDeleted = 0 and SI.Id= @Id;
End
GO


IF object_ID(N'[dbo].[sp_UpdateDisabilitySeverity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateDisabilitySeverity]
GO
Create   Procedure [dbo].[sp_UpdateDisabilitySeverity]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update DisabilitySeverity Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentGoal]
GO
Create   Procedure [dbo].[sp_DeleteStudentGoal]
(
	@StudentId int,
	@AcademicYear nvarchar(25),
	@TermId int
)
AS 
BEGIN
	DELETE FROM Student_Goal WHERE StudentId = @StudentId 
	--And AcademicYear = @AcademicYear And TermId = @TermId
END
GO


IF object_ID(N'[dbo].[sp_GetStudentIntervention]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentIntervention]
GO

Create   Procedure [dbo].[sp_GetStudentIntervention]
(
	@StudentId int,
	@AcademicYear nvarchar(20)
)As
Begin
	Select 
	  Id,
	  StudentId,
	  AcademicYear,
	  TermId,
	  InterventionDate,
	  Outcome,
	  ClassAcademicYearTermId
	From
	StudentIntervention
	Where 
		--AcademicYear = @AcademicYear AND
			StudentId= @StudentId
			And IsNull(IsDeleted,0) = 0
	Order By InterventionDate Asc
	
End
GO


IF object_ID(N'[dbo].[sp_UpdateComorbidCondition]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateComorbidCondition]
GO
Create   Procedure [dbo].[sp_UpdateComorbidCondition]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	 Update ComorbidConditions Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentDocumentById]
GO
Create   Procedure [dbo].[sp_DeleteStudentDocumentById]
(
	@Id int = null,
	@StudentId int
)
as

BEGIN

  -- Delete Student Data ---
  DELETE Student_Medical_History where (@Id IS NOT NULL AND Id = @Id) OR (StudentId = @StudentId AND @Id IS NULL)
	 Select @StudentId
END
GO


IF object_ID(N'[dbo].[sp_GetStudentGoalByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentGoalByStudentId]
GO
Create   Procedure [dbo].[sp_GetStudentGoalByStudentId]
(
	@Id int
)
AS 
BEGIN
	SELECT
		sg.Id,
		sg.StudentId,
		sg.AcademicYear,
		sg.TermId,
		sg.AreaId,
		sg.LongTermGoalId,
		sg.ShortTermGoalId,
		sg.GoalTaskId,
		sg.IsCompleted,		
		sg.CreatedDate,
		sg.CreatedBy,
		sg.StartDate,
		sg.CompletedDate,
		sg.IsAddToTask,
		sg.IsProficient,
		sg.ProgressType
	FROM Student_Goal sg
	inner join Student s on s.Id = sg.StudentId
	--and s.AcademicYear = sg.AcademicYear
	WHERE sg.StudentId = @Id
END
GO


IF object_ID(N'[dbo].[sp_UpdateClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateClass]
GO
Create   Procedure [dbo].[sp_UpdateClass]
(
@Id int,
@SchoolId int,
@ClassName varchar(512),
@StudentCount int,
@BoysCount int,
@GirlsCount int,
@TeacherCount int,
@TeacherStudentRatio varchar(15),
@IsActive bit,
@CreatedBy int,
@UpdatedBy int,
@CreatedDate datetime,
@UpdatedDate datetime
)
as
Begin
    update class set
    SchoolId = ISNULL(@SchoolId,SchoolId),
    ClassName = ISNULL(@ClassName, ClassName),
    StudentCount = ISNULL(@StudentCount,StudentCount),
    BoysCount = ISNULL(@BoysCount, BoysCount),
    GirlsCount = ISNULL(@GirlsCount,GirlsCount), 
    TeacherCount = ISNULL(@TeacherCount, TeacherCount),
    TeacherStudentRatio = ISNULL(@TeacherStudentRatio,TeacherStudentRatio),
    UpdatedBy = @UpdatedBy,
    UpdatedDate = GETDATE()
    where Id = @Id;
    select @Id;

End
GO


IF object_ID(N'[dbo].[sp_DeleteStudentBaseLineGoalsByStudentAndStudentBaseLineId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentBaseLineGoalsByStudentAndStudentBaseLineId]
GO
CREATE proc [dbo].[sp_DeleteStudentBaseLineGoalsByStudentAndStudentBaseLineId] (@StudentId INT, @StudentBaseLineId INT) AS
BEGIN
	DELETE From StudentBaseLineGoal WHERE StudentId = @StudentId AND StudentBaseLineId = @StudentBaseLineId
END
GO


IF object_ID(N'[dbo].[sp_GetStudentEnrollments]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentEnrollments]
GO

Create   Procedure [dbo].[sp_GetStudentEnrollments] (@Id INT)

AS

BEGIN
  SELECT
   *,
   cayt.Name AS 'ClassName',
   t.Name AS 'TermName',
   ay.Name AS 'AcademicYearName',
   sce.IsCurrentActive as [IsStudentClassEnrolmentActive],
   sce.Id as [StudentClassEnrolmentId],
   sce.CreatedDate AS 'EnrolmentDate'
  FROM StudentClassEnrolment sce
  JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
  JOIN Term t on t.Id = cayt.TermId
  JOIN AcademicYear ay on ay.Id = cayt.AcademicYearId
    
  WHERE StudentId = @Id
  ORDER BY sce.CreatedDate  asc

END
GO


IF object_ID(N'[dbo].[sp_UpdateCity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateCity]
GO


-- Create Stored Procedure for Updating City
Create   Procedure [dbo].[sp_UpdateCity]
(
    @Id int,
    @Name nvarchar(512) = NULL,
    @StateId int = NULL,
    @DistrictId int = NULL,
    @TalukaId int = NULL,
    @IsActive bit = NULL,
    @CreatedBy int,
    @CreatedDate datetime,
    @UpdatedBy int,
    @UpdatedDate datetime
)
AS
BEGIN
    UPDATE City_LookUp 
    SET 
        Name = ISNULL(@Name, Name),
        StateId = ISNULL(@StateId, StateId),
        DistrictId = ISNULL(@DistrictId, DistrictId),
        TalukaId = ISNULL(@TalukaId, TalukaId),
        IsActive = ISNULL(@IsActive, IsActive),
        UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
        UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
    WHERE 
        Id = @Id

    SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudentActivityTracker]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudentActivityTracker]
GO
Create   Procedure [dbo].[sp_DeleteStudentActivityTracker](
@Id int
)
As
Begin
	Update StudentActivityTracker Set IsDeleted =1 
	Where Id =@Id;
	Select @Id;
End
GO


IF object_ID(N'[dbo].[sp_GetStudentEnrollmentCurrentActive]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentEnrollmentCurrentActive]
GO

Create   Procedure [dbo].[sp_GetStudentEnrollmentCurrentActive] (@Id INT)

AS

BEGIN
  SELECT
   *,
   cayt.Name AS 'ClassName',
   t.Name AS 'TermName',
   ay.Name AS 'AcademicYearName'
  FROM StudentClassEnrolment scm
  JOIN ClassAcademicYearTerm cayt on cayt.Id = scm.ClassAcademicYearTermId
  JOIN Term t on t.Id = cayt.TermId
  JOIN AcademicYear ay on ay.Id = cayt.AcademicYearId
    
  WHERE StudentId = @Id AND
  scm.IsCurrentActive = 1
  ORDER BY scm.CreatedDate  desc

END
GO


IF object_ID(N'[dbo].[sp_UpdateArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateArea]
GO
Create   Procedure [dbo].[sp_UpdateArea]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder int = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
  -- Update School Data ---
	 Update Area Set
	Name= ISNULL(@Name, Name),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = @IsActive,
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
END
GO


IF object_ID(N'[dbo].[sp_DeleteStudent]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteStudent]
GO

Create   Procedure [dbo].[sp_DeleteStudent]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE Student
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE Student
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentComorbidList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentComorbidList]
GO
Create   Procedure [dbo].[sp_GetStudentComorbidList](
  @SchoolId int,
  @StudentId int
)As
Begin
	Select 
		cc.Id,
		cc.Name,
		Case When IsNUll(scc.Id,0) > 0 Then 1 Else 0 End As IsSelected		
	From StudentComorbidConditions scc	     
		 Left Join ComorbidConditions cc On cc.Id = scc.ComorbidId and scc.StudentId = @StudentId
		 LEft join Student s on s.id = scc.StudentId
	Where s.SchoolId = @SchoolId And IsNUll(s.IsDeleted,0) = 0 And s.IsActive = 1
	      And IsNUll(cc.IsDeleted,0) = 0 AND cc.IsActive = 1
	Order By cc.Id Asc
	
End
GO


IF object_ID(N'[dbo].[sp_UpdateActivityTrackerProgress]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateActivityTrackerProgress]
GO
Create   Procedure [dbo].[sp_UpdateActivityTrackerProgress]
(
@StudentActivityTrackerId int,
@CreatedBy int
)
as
BEGIN

Declare @StudentId int
Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4




  -- Insert School Classes Data ---

  SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentActivityTrackerAreaCursor cursor FOR SELECT AreaId FROM StudentActivityTrackerGoal 
										where StudentActivityTrackerId = @StudentActivityTrackerId
										Group bY AreaId
	OPEN StudentActivityTrackerAreaCursor
	FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = COUNT(*) From StudentActivityTrackerGoal 
							Where StudentActivityTrackerId = @StudentActivityTrackerId
							AND Status = @InProgressStatus

				Select @WIPCount = COUNT(*) From StudentActivityTrackerGoal 
							Where StudentActivityTrackerId = @StudentActivityTrackerId
							AND Status = @InProgressStatus

				Select @ProficientCount = COUNT(*) From StudentActivityTrackerGoal 
							Where StudentActivityTrackerId = @StudentActivityTrackerId
							AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF EXISTS(Select 1 FROM StudentActivityTrackerAreaProgress 
										Where StudentActivityTrackerId = @StudentActivityTrackerId
										AND AreaId = @AreaId)
				BEGIN 

					UPDATE StudentActivityTrackerAreaProgress SET ToFocusCount=@ToFocusCount, WIPCount=@WIPCount, ProficientCount=@ProficientCount,
															TotalCount=@TotalCount,
															ToFocusPercentage=@ToFocusPercentage, WIPPercentage=@WIPPercentage, ProficientPercentage=@ProficientPercentage,
															UpdatedBy=@CreatedBy, UpdatedDate=GETDATE()
															Where StudentActivityTrackerId= @StudentActivityTrackerId  AND AreaId = @AreaId
															AND StudentId = @StudentId

					


				END
				ELSE
				BEGIN 
					INSERT StudentActivityTrackerAreaProgress (StudentActivityTrackerId, StudentId, AreaId,
									ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, UpdatedBy, UpdatedDate)
							Values (@StudentActivityTrackerId, @StudentId, @AreaId,
									@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
									@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, @CreatedBy, GETDATE())
				END
				PRINT @ToFocusCount
				
			FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId

		END
		CLOSE StudentActivityTrackerAreaCursor
	DEALLOCATE StudentActivityTrackerAreaCursor 
	   	 
	

END
GO


IF object_ID(N'[dbo].[sp_DeleteState]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteState]
GO


Create   Procedure [dbo].[sp_DeleteState]
(
    @Id int
)
AS
BEGIN
    -- Mark the State as Deleted --
    UPDATE State_LookUp 
    SET IsDeleted = 1 
    WHERE Id = @Id;
    
    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentClassEnrolmentHistory]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentClassEnrolmentHistory]
GO
Create   Procedure [dbo].[sp_GetStudentClassEnrolmentHistory]
(
    @StudentClassEnrolmentId INT NULL,
    @SchoolId INT NULL
)
AS
BEGIN
    SELECT
        sche.Id,
        sche.ParentId,
        sche.StudentClassEnrolmentId,
        sche.StudentId,
		s.FirstName as StudentFirstName,
		s.LastName as StudentLastName,
        sche.ClassAcademicYearTermId,
        ay.Name AS AcademicYear,
        t.Name AS Term,
		cat.Name as ClassName,
        sche.Remark,
        sche.IsCurrentActive,
        sche.CreatedBy,
        sche.CreatedDate,
        au.FirstName + ' ' + au.LastName AS UpdatedBy,
        sche.UpdatedDate,
        sche.IsDeleted,
        sche.Activity,
        sche.HistoryCreatedDate,
        sche.HistoryUpdatedBy
    FROM StudentClassEnrolmentHistory sche
    JOIN ClassAcademicYearTerm cat ON sche.ClassAcademicYearTermId = cat.Id
    JOIN AcademicYear ay ON cat.AcademicYearId = ay.Id
    JOIN Term t ON cat.TermId = t.Id
    JOIN Student s ON sche.StudentId = s.Id
    JOIN School sch ON s.SchoolId = sch.Id
    LEFT JOIN AspNetUsers au ON sche.UpdatedBy = au.Id
    WHERE (ISNULL(@StudentClassEnrolmentId, 0) = 0 OR sche.StudentClassEnrolmentId = @StudentClassEnrolmentId)
      AND (ISNULL(@SchoolId, 0) = 0 OR sch.Id = @SchoolId)
	  AND sche.Activity NOT IN ('ACDMC YR CHANGE', 'TERM CHANGE')
    ORDER BY sche.Id DESC;
END
GO


IF object_ID(N'[dbo].[sp_UpdateActivityTracker]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateActivityTracker]
GO
Create   Procedure [dbo].[sp_UpdateActivityTracker](  
  @Id int,  
  @StudentId int,   
  @AcademicYear nvarchar(25),  
  @TermId int,  
  @MajorImprovements nvarchar(max),  
  @AreasToBeImprovedOnNextYear nvarchar(max),  
  @BehaviouralObservations nvarchar(max),   
  @CreatedBy int,  
  @CreatedDate datetime,  
  @UpdatedBy int,  
  @UpdatedDate datetime,  
  @IsActive bit,
  @IsFreeze bit,
  @PresentDays int,
  @TotalDays int,
  @Notes nvarchar(max)

)As  
Begin  
   Update StudentActivityTracker Set  
   AcademicYear = @AcademicYear,  
   TermId = @TermId,  
   MajorImprovements = @MajorImprovements,  
   AreasToBeImprovedOnNextYear = @AreasToBeImprovedOnNextYear,  
   BehaviouralObservations = @BehaviouralObservations,     
   UpdatedBy =@UpdatedBy,  
   UpdatedDate = @UpdatedDate,
   IsFreeze=@IsFreeze,
   PresentDays=@PresentDays,
   TotalDays=@TotalDays,
   Notes=@Notes
   Where Id = @Id;   
   Select @Id;  
End
GO


IF object_ID(N'[dbo].[sp_DeleteShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteShortTermGoal]
GO
Create   Procedure [dbo].[sp_DeleteShortTermGoal]
(
    @Id int
)
AS
BEGIN
    Update ShortTermGoal Set IsDeleted = 1 Where Id = @Id
	 Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetStudentClassEnrolmentAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentClassEnrolmentAuditLog]
GO
Create   Procedure [dbo].[sp_GetStudentClassEnrolmentAuditLog]
(
    @Id INT NULL,
    @SchoolId INT NULL,
    @ActivityFilter INT NULL --0=all,1=activityyear change,2=term change
)
AS
BEGIN
    SELECT
    sche.Id,
    sche.ParentId,
    sche.StudentClassEnrolmentId,
    sche.StudentId,
    s.FirstName + ' ' + s.LastName AS StudentName,
    sch.[Name] AS SchoolName,
    sche.ClassAcademicYearTermId,
    ay.Name AS AcademicYear,
    t.Name AS Term,
    sche.Remark,
    sche.IsCurrentActive,
    cb.FirstName + ' ' + cb.LastName AS CreatedBy,
    sche.CreatedDate,
    au.FirstName + ' ' + au.LastName AS UpdatedBy,
    sche.UpdatedDate,
    sche.IsDeleted,
    sche.Activity,
    sche.HistoryCreatedDate,
    sche.HistoryUpdatedBy,
	prevAY.Name AS PreviousAcademicYear,
    prevT.Name AS PreviousTerm
	FROM StudentClassEnrolmentHistory sche
	JOIN StudentClassEnrolment sce ON sce.Id = sche.StudentClassEnrolmentId
	JOIN ClassAcademicYearTerm cat ON sche.ClassAcademicYearTermId = cat.Id
	JOIN AcademicYear ay ON cat.AcademicYearId = ay.Id
	JOIN Term t ON cat.TermId = t.Id
	JOIN Student s ON sche.StudentId = s.Id
	JOIN School sch ON s.SchoolId = sch.Id
	LEFT JOIN AspNetUsers cb ON sche.CreatedBy = cb.Id
	LEFT JOIN AspNetUsers au ON sche.UpdatedBy = au.Id
	LEFT JOIN StudentClassEnrolment prevSch ON sche.ParentId = prevSch.Id
	LEFT JOIN ClassAcademicYearTerm prevCat ON prevSch.ClassAcademicYearTermId = prevCat.Id
	LEFT JOIN AcademicYear prevAY ON prevCat.AcademicYearId = prevAY.Id
	LEFT JOIN Term prevT ON prevCat.TermId = prevT.Id
	WHERE (ISNULL(@Id, 0) = 0 OR sche.StudentClassEnrolmentId = @Id)
	  AND (ISNULL(@SchoolId, 0) = 0 OR sch.Id = @SchoolId)
	  AND (ISNULL(@ActivityFilter, 0) = 0 
		   OR (@ActivityFilter = 1 AND sche.Activity = 'ACDMC YR CHANGE') 
		   OR (@ActivityFilter = 2 AND sche.Activity = 'TERM CHANGE'))
	ORDER BY sche.Id DESC;
END
GO


IF object_ID(N'[dbo].[sp_UpdateAccessToken]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateAccessToken]
GO


Create   Procedure [dbo].[sp_UpdateAccessToken]
	@UserId int,
	@AccessToken nvarchar(max),
	@RefreshToken nvarchar(max),
	@IssuedDateTime datetime,
	@AccessTokenExpireDate datetime,
	@RefreshTokenExpireDate datetime
AS
UPDATE AccessTokens SET
	AccessToken = @AccessToken,
	RefreshToken = @RefreshToken,
	IssuedDateTime = @IssuedDateTime,
	AccessTokenExpireDate = @AccessTokenExpireDate,
	RefreshTokenExpireDate = @RefreshTokenExpireDate
WHERE UserId = @UserId

Select @UserId
GO


IF object_ID(N'[dbo].[sp_DeleteSchool]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteSchool]
GO

Create   Procedure [dbo].[sp_DeleteSchool]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE School
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE School
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentById]
GO

Create   Procedure [dbo].[sp_GetStudentById]
(
    @Id int
)
AS
BEGIN
    SELECT 
        s.* ,
		cayt.Id as 'ClassAcademicYearTermId',
		cayt.AcademicYearId,
		ay.Name as 'AcademicYear',
		cayt.TermId,
		c.ClassName,
		(Select STRING_AGG (e.Name,', ') AS csv  FROM Educator e join EducatorClassEnrolment ece ON e.Id =  ece.EducatorId Where ece.ClassAcademicYearTermId = cayt.Id) AS EducatorNme
    FROM 
        Student s
		LEFT JOIN (Select top 1 * FROM StudentClassEnrolment where StudentId = @Id order by CreatedDate desc) sce on sce.StudentId = s.Id
		LEFT JOIN ClassAcademicYearTerm cayt on sce.ClassAcademicYearTermId = cayt.Id 
		Left join AcademicYear ay on cayt.AcademicYearId = ay.id
		Left Join Class c on s.ClassId = c.Id
    WHERE 
        s.Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_UpdateAcademicYearClasses]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateAcademicYearClasses]
GO
Create   Procedure [dbo].[sp_UpdateAcademicYearClasses]
(

@SchoolId int,
@AcademicYearClasses dbo.AcademicYearClassesTable READONLY,
@CreatedBy int,  
--@CreatedDate datetime,  
@UpdatedBy int  
--@UpdatedDate datetime  
)
as
BEGIN

Declare @Id int
Declare @AcademicYearId int
Declare @Name varchar(512)
Declare @NiepidClassId int

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	DECLARE AcademicYearClassCursor cursor FOR SELECT Id, AcademicYearId, Name, NiepidClassId  FROM @AcademicYearClasses 
	OPEN AcademicYearClassCursor
	FETCH NEXT FROM AcademicYearClassCursor INTO @Id, @AcademicYearId, @Name, @NiepidClassId
		WHILE @@FETCH_STATUS = 0
		BEGIN



				--DECLARE TermCursor cursor FOR SELECT Id FROM [Term] Where SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId 
				--OPEN TermCursor
				--FETCH NEXT FROM TermCursor INTO @TermId
				--	WHILE @@FETCH_STATUS = 0
				--	BEGIN
					
					UPDATE ClassAcademicYearTerm SET Name = @Name, NiepidClassId = @NiepidClassId,
												UpdatedBy = @UpdatedBy, UpdatedDate = GETDATE()
												WHERE SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId AND
														--TermId = @TermId AND
														IsDeleted = 0 AND
														Name = (Select Name From ClassAcademicYearTerm Where Id = @Id)


					UPDATE ClassAcademicYearTerm SET Name = @Name, NiepidClassId = @NiepidClassId,
												UpdatedBy = @UpdatedBy, UpdatedDate = GETDATE()
												WHERE SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId AND
														TermId = @TermId AND
														IsDeleted = 0 AND
														Id = @Id
														

							 --INSERT INTO ClassAcademicYearTerm(SchoolId,AcademicYearId, TermId, Name, NiepidClassId,
							 --  IsActive, CreatedBy, CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)

								--VALUES(@SchoolId, @AcademicYearId, @TermId, @Name, @NiepidClassId,
								--1, @CreatedBy, GETDATE(),@CreatedBy,GETDATE(),0)
						
								--FETCH NEXT FROM TermCursor INTO @TermId
								--INSERT INTO @IdTable (Id) SELECT SCOPE_IDENTITY();
				--	END
				--	CLOSE TermCursor
				--DEALLOCATE TermCursor 
				
			FETCH NEXT FROM AcademicYearClassCursor INTO @Id, @AcademicYearId, @Name, @NiepidClassId

		END
		CLOSE AcademicYearClassCursor
	DEALLOCATE AcademicYearClassCursor 
	   	 

		 Select * FROM ClassAcademicYearTerm Where Id in ( SELECT Id FROM @AcademicYearClasses)

		

END
GO


IF object_ID(N'[dbo].[sp_DeleteQualification]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteQualification]
GO
Create   Procedure [dbo].[sp_DeleteQualification]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update Qualification_LookUp Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentByAadhar]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentByAadhar]
GO

Create   Procedure [dbo].[sp_GetStudentByAadhar]
(
    @Aadhar nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
   Select  top 1 s.* from Student s
				where s.Aadhar = @Aadhar AND (ISNULL(@SchoolId,'') = '' OR s.SchoolId = @SchoolId)
END
GO


IF object_ID(N'[dbo].[sp_UpdateAcademicYear]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateAcademicYear]
GO
Create   Procedure [dbo].[sp_UpdateAcademicYear]
(
@Id int,
@SchoolId int,
@Name varchar(512),
@Abbreviation varchar(512),
@StartDate datetime,
@EndDate datetime,
@Term1StartDate datetime,
@Term1EndDate datetime,
@Term2StartDate datetime,
@Term2EndDate datetime,
@IsCurrentActive bit,
@IsActive bit,
@CreatedBy int,
@UpdatedBy int,
@CreatedDate datetime,
@UpdatedDate datetime)
as
Begin
    update AcademicYear set
    SchoolId = ISNULL(@SchoolId,SchoolId),
    Name = ISNULL(@Name, Name),
    Abbreviation = ISNULL(@Abbreviation,Abbreviation),
    StartDate = ISNULL(@StartDate, StartDate),
    EndDate = ISNULL(@EndDate,EndDate), 
    IsCurrentActive = ISNULL(@IsCurrentActive, IsCurrentActive),
    UpdatedBy = @UpdatedBy,
    UpdatedDate = GETDATE()
    where Id = @Id;
    select @Id;

	UPDATE Term SET StartDate = @Term1StartDate, EndDate = @Term1EndDate Where AcademicYearId = @Id AND Name = 'Term 1'
	UPDATE Term SET StartDate = @Term2StartDate, EndDate = @Term2EndDate Where AcademicYearId = @Id AND Name = 'Term 2'

End
GO


IF object_ID(N'[dbo].[sp_DeletePtmDetails]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeletePtmDetails]
GO
Create   Procedure [dbo].[sp_DeletePtmDetails]
(
	@Id int
)
As
Begin
	Update PTMDetails Set IsDeleted =1 Where Id = @Id;
	Select @Id;
		
End
GO


IF object_ID(N'[dbo].[sp_GetStudentBaseLineSavedGoalsDataForReports]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentBaseLineSavedGoalsDataForReports]
GO
Create   Procedure [dbo].[sp_GetStudentBaseLineSavedGoalsDataForReports](@StudentId INT, @StudentBaseLineId INT) AS
BEGIN
	select sbg.*,c.NiepidClassId from StudentBaseLineGoal sbg
	 JOIN StudentBaseLine sb on sb.Id = sbg.StudentBaseLineId
	 JOIN ClassAcademicYearTerm c on c.Id = sb.ClassAcademicYearTermId and c.IsActive = 1 and c.IsDeleted = 0
	WHERE sbg.StudentId = @StudentId AND StudentBaseLineId = @StudentBaseLineId
END
GO


IF object_ID(N'[dbo].[sp_TherapyReports]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_TherapyReports]
GO
Create   Procedure [dbo].[sp_TherapyReports](	
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),
	@TermId int = 0,
	@ClassId int = 0
)As
Begin
	Select 
		TL.Id,TL.TherapyName,
		Sum(IsNull(T.Parents,0))  As Parents,
		Sum(IsNull(T.Students,0)) As Students
	From Therapy_Lookup  TL
	Left Join
	(
		Select Therapyid, 
		Case When IsNull(ST.NumberOfParentSessions,0) In (0,1)  Then 1 
			 When IsNull(ST.NumberOfParentSessions,0) >= 2		 Then 2
		End As Parents,
		Case When IsNull(ST.NumberOfStudentSessions,0) > 0 Then 1 End As Students
		From Student S 		    
			 Join StudentTherapy ST On S.Id = ST.StudentId	
		Where S.IsActive = 1 And IsNull(S.IsDeleted,0) = 0 And
			  (@AcademicYear = '0' Or ST.AcademicYear = @AcademicYear) And 
			  (@SchoolId = '0' Or S.SchoolId = @SchoolId) And
			  (@ClassId = 0 Or 
			    (Select Count(*) From StudentHistory SH Where  SH.StudentId = S.Id And SH.AcademicYear = @AcademicYear And SH.ClassId = @ClassId) >0
			  ) And ST.IsActive = 1 And IsNull(ST.IsDeleted,0) = 0			  
	 
	) T On TL.Id = T.TherapyId

	Group By TL.Id,Tl.TherapyName
	Order By TL.Id
End
GO


IF object_ID(N'[dbo].[sp_DeleteOccupation]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteOccupation]
GO
Create   Procedure [dbo].[sp_DeleteOccupation]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update OccupationMaster Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentBaseLineGoalsListByStudentIdAndStudentBaseLineId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentBaseLineGoalsListByStudentIdAndStudentBaseLineId]
GO
Create   Procedure [dbo].[sp_GetStudentBaseLineGoalsListByStudentIdAndStudentBaseLineId](@StudentId INT, @StudentBaseLineId INT) AS
BEGIN
	select * from StudentBaseLineGoal WHERE StudentId = @StudentId AND StudentBaseLineId = @StudentBaseLineId
END
GO


IF object_ID(N'[dbo].[sp_TermChangeStudnets]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_TermChangeStudnets]
GO

Create   Procedure [dbo].[sp_TermChangeStudnets]
(
@StudentClasses dbo.StudentClassTable READONLY,
@CreatedBy int
)
as
BEGIN

Declare @StudentId int
Declare @Term1ClassAcademicYearTermId int
Declare @Term2ClassAcademicYearTermId int
Declare @ClassName varchar(512)
Declare @AcademicYearId int
Declare @Term2Id int
DECLARE @ParentId int;
DECLARE @InsertedId int;

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	Select @Term1ClassAcademicYearTermId = ClassAcademicYearTermId FROM StudentClassEnrolment Where StudentId = (Select top 1 StudentId FROM @StudentClasses) AND IsCurrentActive = 1

	Select @AcademicYearId = AcademicYearId, @ClassName = Name FROM ClassAcademicYearTerm Where Id = @Term1ClassAcademicYearTermId

	Select @Term2Id = Id FROM Term Where AcademicYearId = @AcademicYearId and Name = 'Term 2'

	Select @Term2ClassAcademicYearTermId = Id FROM ClassAcademicYearTerm Where AcademicYearId= @AcademicYearId AND TermId = @Term2Id AND Name = @ClassName


	DECLARE StudentClassCursor cursor FOR SELECT StudentId FROM @StudentClasses 
	OPEN StudentClassCursor
	FETCH NEXT FROM StudentClassCursor INTO @StudentId
		WHILE @@FETCH_STATUS = 0
		BEGIN
				DECLARE @ParentIdTable TABLE (Id int);

				-- Get current ID and store in the parent id for log 
				SELECT @ParentId = Id 
				FROM StudentClassEnrolment 
				WHERE StudentId = @StudentId AND IsCurrentActive = 1

				UPDATE StudentClassEnrolment SET IsCurrentActive = 0, UpdatedBy=@CreatedBy, UpdatedDate = GETDATE() 
								Where StudentId = @StudentId AND IsCurrentActive = 1

				INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId,IsCurrentActive, 
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					OUTPUT inserted.Id INTO @ParentIdTable(Id)
					Values(@StudentId, @Term2ClassAcademicYearTermId, 1, @CreatedBy, GETDATE(),@CreatedBy, GETDATE(),0)

					SELECT @InsertedId = Id FROM @ParentIdTable

				INSERT INTO StudentClassEnrolmentHistory(
					ParentId, StudentClassEnrolmentId, StudentId, ClassAcademicYearTermId, 
					IsCurrentActive, CreatedBy, CreatedDate, UpdatedBy, UpdatedDate, 
					IsDeleted, Activity, HistoryCreatedDate, HistoryUpdatedBy
				)
				SELECT 
					@ParentId, @InsertedId, StudentId, ClassAcademicYearTermId, IsCurrentActive, 
					CreatedBy, CreatedDate, UpdatedBy, UpdatedDate, 
					IsDeleted, 'TERM CHANGE', GETDATE(), @CreatedBy
				FROM StudentClassEnrolment WHERE Id = @InsertedId;

			FETCH NEXT FROM StudentClassCursor INTO @StudentId

		END
		CLOSE StudentClassCursor
	DEALLOCATE StudentClassCursor 
	   	 
	

END
GO


IF object_ID(N'[dbo].[sp_DeleteNiepidClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteNiepidClass]
GO
Create   Procedure [dbo].[sp_DeleteNiepidClass]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update NiepidClass Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentBaseLineGoalByStudentId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentBaseLineGoalByStudentId]
GO
Create   Procedure [dbo].[sp_GetStudentBaseLineGoalByStudentId] (@Id INT)
AS
BEGIN
	select * from StudentBaseLineGoal WHERE StudentId = @Id
END
GO


IF object_ID(N'[dbo].[sp_TeacherStudentRatioRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_TeacherStudentRatioRpt]
GO

Create   Procedure [dbo].[sp_TeacherStudentRatioRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	DECLARE @StudentCount TABLE(SchoolName nvarchar(1024), [Count] int)
	DECLARE @TeacherCount TABLE(SchoolName nvarchar(1024), [Count] int)


	INSERT INTO @StudentCount (SchoolName, [Count])
	SELECT name AS [label]
		,COUNT(CASE WHEN id IS NOT NULL THEN 1 ELSE NULL END) AS [Count]
	FROM (
		SELECT distinct sd.id
			,isnull(sh.name, 'Not Assigned') name
			,st.Id AS stateid
		FROM school sh
		left JOIN student sd ON sd.schoolid = sh.id 
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		inner JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--left JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0 and ay.Name = '2024-2025'
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,StudentId
		--	FROM StudentClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) sce ON sce.StudentId = sd.Id	
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = sce.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0 
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC



	INSERT INTO @TeacherCount  (SchoolName, [Count])
	SELECT name AS [label]
		,COUNT(CASE WHEN id IS NOT NULL THEN 1 ELSE NULL END) AS [Count]
	FROM (
		SELECT distinct e.id
			,isnull(sh.name, 'Not Assigned') name
			,st.Id AS stateid
		FROM school sh
		left JOIN Educator e ON e.schoolid = sh.id 
			AND e.isactive = 1
			AND e.isdeleted = 0
		inner JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--left JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0 and ay.Name = '2024-2025'
		--LEFT JOIN (
		--	SELECT ClassAcademicYearTermId
		--		,EducatorId
		--	FROM EducatorClassEnrolment
		--	WHERE iscurrentactive = 1
		--	) ece ON ece.EducatorId = e.Id	
		--LEFT JOIN ClassAcademicYearTerm cayt ON cayt.Id = ece.ClassAcademicYearTermId
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0 
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR e.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC


	Select sc.SchoolName as [label],  cast(round(CAST(sc.[Count] AS DECIMAL(4,2)) / CAST(tc.[Count] AS DECIMAL(4,2)),2) AS DECIMAL(4,2)) AS [Count] FROM @StudentCount sc
		JOIN @TeacherCount tc on sc.SchoolName = tc.SchoolName



	--SELECT Name AS [label]
	--	,count(isnull(Id, 0)) AS [Count]
	--FROM (
	--	SELECT isnull(CAST(s.TeacherStudentRatio AS DECIMAL), 0) AS Id
	--		,s.Name
	--	FROM School s
	--	INNER JOIN Student st ON st.SchoolId = s.Id
	--		AND IsNull(st.IsActive, 0) = 1
	--		AND IsNull(st.IsDeleted, 0) = 0
	--	INNER JOIN AcademicYear ay ON ay.SchoolId = s.Id 
	--	    AND ay.IsActive = 1 
	--		AND ay.IsDeleted = 0
	--	LEFT JOIN (
	--		SELECT cayt.id
	--			,se.studentid
	--			,cayt.schoolid
	--		FROM StudentClassEnrolment se
	--		INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
	--			AND cayt.isActive = 1
	--		) stp ON stp.schoolid = s.id
	--		AND stp.studentid = st.Id
	--	WHERE (
	--			Isnull(@SchoolIds, '0') = '0'
	--			OR s.Id IN (
	--				SELECT cast(value AS INT)
	--				FROM STRING_SPLIT(@SchoolIds, ',')
	--				)
	--			)
	--		AND s.IsActive = 1
	--		AND s.IsDeleted = 0
	--		AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
	--		AND (
	--			isnull(@StateId, 0) = 0
	--			OR S.StateId = @StateId
	--			)
	--		AND (
	--			isnull(@GenderId, 0) = 0
	--			OR st.GenderId = @GenderId
	--			)
	--		AND (
	--			isnull(@ClassIds, '0') = '0'
	--			OR stp.Id IN (
	--				SELECT cast(value AS INT)
	--				FROM STRING_SPLIT(@ClassIds, ',')
	--				)
	--			)
	--	) cd
	--GROUP BY Name
	--ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteLongTermGoalArea_Map]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteLongTermGoalArea_Map]
GO
Create   Procedure [dbo].[sp_DeleteLongTermGoalArea_Map]  
(  
    @Id int  
)  
AS  
BEGIN  
	Delete from LongTermGoal_Area_Mapping Where LongTermGoalId = @Id
 SELECT @Id;  
END
GO


IF object_ID(N'[dbo].[sp_GetStudentBaseLineGoalByStudentBaseLineId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentBaseLineGoalByStudentBaseLineId]
GO
Create   Procedure [dbo].[sp_GetStudentBaseLineGoalByStudentBaseLineId](@StudentBaseLineId INT)
AS
BEGIN
	SELECT * From StudentBaseLineGoal where StudentBaseLineId = @StudentBaseLineId AND ISNULL(IsDeleted,0) = 0
END
GO


IF object_ID(N'[dbo].[sp_TeacherReports]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_TeacherReports]
GO
Create   Procedure [dbo].[sp_TeacherReports](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),
	@TermId int = 0,
	@ClassId int = 0,
	@TeacherId nvarchar(4000),
	@GenderId int = 0,
	@ClassIds nvarchar(3000)
)As
Begin
	If(@ReportType In('Gender','Education','Experience','RCICertified','Location'))
		Begin
			WITH Teachers(TeacherId,Gender,Education,Experience,RCICertified,[Location])
			As(
				Select				    
					distinct E.Id As TeacherId,
					Case 
						When E.GenderId = 1 Then 'Male'
						When E.GenderId = 2 Then 'Female'
					    Else 'Transgender'
					End As Gender,
					Q.[Name] As Education,
					Case When IsNull(E.Experience,0) < 2 Then 'Fresher'
					     When IsNull(E.Experience,0) between 2 and 5 Then '2 to 5 years'
					     When IsNull(E.Experience,0) between 5 and 10 Then '5 to 10 years'
						 Else '10 years and above'
					End Experience,
					Case When  E.RCICertificationURL Is Null Then 'No'
					     When  E.RCICertificationURL Is Not Null Then 'Yes'
					End RCICertified,
					(IsNull(CL.Name,'')+','+IsNull(DL.Name,'')+','+IsNull(SL.Name,'')) As [Location]
				From Educator  E						
					Left Join Qualification_LookUp Q On E.Qualification = Q.Id And E.Qualification Is Not Null
					Left Join City_LookUp CL On E.CityId = CL.Id And E.CityId Is Not Null
				    Left Join District_LookUp DL On E.DistrictId = DL.Id And E.DistrictId Is Not Null
				    Left Join State_LookUp SL On E.StateId = SL.Id And E.StateId Is Not Null
					Left join (select EducatorId,ClassId,SchoolId from (select ec.EducatorId,ct.Id as ClassID,ct.SchoolId, RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId 
					from ClassAcademicYearTerm ct 
					inner join EducatorClassEnrolment ec on ec.ClassAcademicYearTermId = ct.Id
					and IsNull(ct.IsDeleted, 0) = 0) T 
					where T.RankId = 1 )ctm on ctm.EducatorId = E.Id and ctm.SchoolId = E.SchoolId
				Where (@SchoolId = 0 Or E.SchoolId = @SchoolId) And E.IsActive = 1 And IsNull(E.IsDeleted,0) = 0
				    And (@GenderId = 0 or E.GenderId = @GenderId) 
					And (isnull(@ClassIds, '0') =  '0' OR ctm.ClassId in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
			)
			Select 			   
				Case When @ReportType = 'Gender' Then Gender
				     When @ReportType = 'Education' Then Education
					 When @ReportType = 'Experience' Then Experience
					 When @ReportType = 'RCICertified' Then RCICertified
					 When @ReportType = 'Location' Then [Location]
				End [Label],
				Count(distinct TeacherId) [Count]
			From Teachers
			Group By 
					Case When @ReportType = 'Gender' Then Gender
						 When @ReportType = 'Education' Then Education
						 When @ReportType = 'Experience' Then Experience
						 When @ReportType = 'RCICertified' Then RCICertified
						 When @ReportType = 'Location' Then [Location]
					End	
			Order by [Count] desc
         
		End
	Else If(@ReportType = 'Performance')
		Begin			
			WITH Performance (TeacherName,ClassName,AreaId,TaskCount,Completed)
			As(
				Select 
				e.Name As TeacherName,
				c.ClassName,
				IsNull(sg.AreaId,0) As AreaId,
				Count(sg.goaltaskid) As TaskCount,
				Count(case when isnull(iscompleted,0) = 1then 1 end) as Completed
				From Educator e
				Inner Join Class_Teacher_Mapping ct On e.id = ct.TeacherId
				Inner Join Class c On ct.ClassId = c.Id
				Left  Join Student s On c.Id = s.ClassId
				Left  Join Student_Goal sg On s.Id = sg.StudentId

				Where (@SchoolId= 0 Or e.SchoolId = @SchoolId) And e.IsActive = 1 And isnull(e.isdeleted,0) = 0
						And ( @AcademicYear = '0' Or sg.AcademicYear = @AcademicYear)
						And ( @TermId = 0 Or sg.TermId =@TermId)
						And  e.Id In(SELECT cast(value as int)  FROM STRING_SPLIT(@TeacherId, ',') )
				Group By E.Name,c.ClassName,sg.AreaId
			)
			Select 
			TeacherName,ClassName,AreaId,round((cast(Completed as float)/cast(TaskCount as float))*100,2) As Completed
			From Performance Where TaskCount > 0  
		End
End
GO


IF object_ID(N'[dbo].[sp_DeleteLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteLongTermGoal]
GO
Create   Procedure [dbo].[sp_DeleteLongTermGoal]  
(  
    @Id int  
)  
AS  
BEGIN  
    Update LongTermGoal Set IsDeleted = 1 Where Id = @Id  
	Update LongTermGoal_Area_Mapping Set IsDeleted = 1 Where LongTermGoalId = @Id
 SELECT @Id;  
END
GO


IF object_ID(N'[dbo].[sp_GetStudentBAListForDownload]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentBAListForDownload]
GO
Create   Procedure [dbo].[sp_GetStudentBAListForDownload](
 @Id int
)
As
Begin
	SELECT
		sba.Id,
		sba.StudentId,
		sba.AreaId,
		ba.Name As AreaName,
		sba.SubAreaId,
		bsa.Name As SubAreaName,
		sba.CheckListId,
		bca.Name As CheckListName,
		sba.ResponseId,
		br.Name As Response,
		sba.AssessmentDate,
		bca.IsAboveFourteenArea
	FROM Student_BA_Assessment sba
	Join BA_Area ba ON sba.AreaId = ba.Id
	Join BA_SubArea bsa ON sba.SubAreaId = bsa.Id
	Join BA_Response br ON sba.ResponseId = br.Id
	Join BA_CheckList bca
		ON bca.Id =  sba.CheckListId
	WHERE StudentId = @Id
End
GO


IF object_ID(N'[dbo].[sp_TeacherEduWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_TeacherEduWiseRpt]
GO

Create   Procedure [dbo].[sp_TeacherEduWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(Id, 0)) AS [Count]
	FROM (
		SELECT DISTINCT e.Id AS Id
			,q.[Name]
		FROM Educator e
		LEFT JOIN school sh ON sh.Id = e.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN Qualification_LookUp q ON q.Id = e.Qualification
		--LEFT JOIN ClassAcademicYearTerm cl ON cl.SchoolId = sh.ID
		--	AND cl.IsActive = 1
			--AND Isnull(cl.IsDeleted, 0) = 0

			JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
			JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
			JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR e.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isNull(@GenderId, 0) = 0
				OR e.GenderId = @GenderId
				)
			AND e.IsActive = 1
			AND IsNull(e.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY Name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteGoalTasks]
GO
Create   Procedure [dbo].[sp_DeleteGoalTasks]
(
@Id int
)
AS
BEGIN
    Update GoalTask Set IsDeleted = 1 Where Id = @Id

	Select @Id

END
GO


IF object_ID(N'[dbo].[sp_GetStudentAuditLog]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentAuditLog]
GO

Create   Procedure [dbo].[sp_GetStudentAuditLog]
(
	@Id int NULL
)
As
Begin
	-- CTE to aggregate comorbid conditions per student
    WITH ComorbiditiesCTE AS (
        SELECT 
            scc.StudentId,
            STRING_AGG(cc.Name, ', ') AS ComorbidConditions
        FROM 
            StudentComorbidConditions scc
        JOIN 
            ComorbidConditions cc ON scc.ComorbidId = cc.Id
        WHERE 
            scc.StudentId IS NOT NULL
        GROUP BY 
            scc.StudentId
    )
	Select
	sh.Id,
	sh.ParentId,
	sh.StudentId,
	sh.FirstName,
	sh.LastName,
	s.Name As SchoolName,
	sh.GenderId,
	sh.DOB,
	sh.GRNo,
	cayt.Name As ClassName,
	e.Name As TeacherName,	
	sh.Aadhar,
	sh.Address1,
	sh.Address2,
	sh.Locality,
	c.Name As CityName,
	t.Name As TalukName,
	d.Name As DistrictName,
	st.Name As StateName,
	cr.Name As CountryName,
	sh.Pincode,
	sh.BirthCertificateUrl,
	sh.DisabilityCertificateUrl,
	sh.UDIDURL,
	sh.IQReportUrl,
	--sh.AcademicYear,
	ay.Name As AcademicYear,
	sh.IsActive,
	au.FirstName+' '+au.LastName As UpdatedBy,
	sh.UpdatedDate,
	sh.Activity,
	sh.NumberOfSiblings,
	sh.FamilyMedicalHistory,
	dt.[Name] As DisabilityType,
	ds.[Name] As DisablitySeverity,
	ISNULL(ccte.ComorbidConditions, 'None') AS Comorbidity
	From StudentHistory sh	
	Join City_LookUp c on sh.CityId = c.Id
	Join Taluk_LookUp t on sh.TalukId = t.Id
	Join District_LookUp d on sh.DistrictId = d.Id
    Join State_LookUp st on sh.StateId = st.Id
	Join Country_LookUp cr on sh.CountryId =cr.Id
	Join School s on sh.SchoolId = s.Id
	Left Join ClassAcademicYearTerm cayt on sh.ClassId = cayt.Id --In trigger ClassAcademicYearTermId is stored as ClassId
	Left Join AcademicYear ay on cayt.AcademicYearId = ay.Id
	Left Join Educator e on sh.EducatorId = e.Id
	Left Join AspNetUsers au on sh.UpdatedBy = au.Id
	Left Join DisabilityType dt on sh.DisabilityTypeId = dt.Id
	Left Join DisabilitySeverity ds on sh.SeverityTypeId = ds.Id
	LEFT JOIN ComorbiditiesCTE ccte ON sh.StudentId = ccte.StudentId
	Where IsNull(@Id,0) = 0 Or sh.StudentId = @Id
	--Order By sh.SchoolId Asc,sh.StudentId Asc, isnull(sh.ParentId,0) Asc
	Order By sh.Id DESC
End
GO


IF object_ID(N'[dbo].[sp_StudentReports]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_StudentReports]
GO
Create   Procedure [dbo].[sp_StudentReports](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),
	@TermId int = 0,
	@ClassId int = 0
)As
Begin
WITH Student_CTE (StudentId,DisabilityType,Gender,Class,AgeGroup,StudentName,[Location],IncomeGroup,Siblings)
AS
(
  Select 
  S.Id As StudentId,
  ISNULL(Dt.Name,'Not Assigned') As DisabilityType,
  Case 
	When S.GenderId = 1 Then 'Male' 
	When S.GenderId = 2 Then 'Female' 
	Else 'Others'
  End As Gender,
  IsNull(C.ClassName,'Not Linked') As Class,
  Case 
	When (datediff(year,S.DOB,getdate()) < 11) Then '05 to 10'
	When (datediff(year,S.DOB,getdate()) < 16) Then '10 to 15'
	Else '15 And Above'
  End As AgeGroup, 
  (IsNull(S.FirstName,'')+' '+IsNull(S.LastName,'')) As StudentName,
  (IsNull(CL.Name,'')+','+IsNull(DL.Name,'')+','+IsNull(SL.Name,'')) As [Location],
  IsNull((
	Select IL.Name  From IncomeType_LookUp IL Where IL.Id =
	(
		Select IsNull(max(IncomeTypeId),0) From Family F
		Where F.StudentId = S.StudentId And F.IsActive = 1 And IsNull(F.IsDeleted,0) =0
	)
  ),'Not Assigned') As IncomeGroup,
  IsNull((Select IsNull(max(NumberOfSiblings),0) From Family F
		Where F.StudentId = S.StudentId And F.IsActive = 1 And IsNull(F.IsDeleted,0) =0),0) As Siblings
  From  StudentHistory S
   Left Join Class C On  S.ClassId = C.Id  And IsNUll(C.IsDeleted,0) = 0 
   Left Join City_LookUp CL On S.CityId = CL.Id And S.CityId Is Not Null
   Left Join District_LookUp DL On S.DistrictId = DL.Id And S.DistrictId Is Not Null
   Left Join State_LookUp SL On S.StateId = SL.Id And S.StateId Is Not Null
   Left Join DisabilityType DT on S.DisabilityTypeId = DT.Id and S.DisabilityTypeId Is not null
   Left Join Student_Goal sg On S.Id = sg.StudentId And sg.AcademicYear = @AcademicYear And ( @TermId = 0 Or sg.TermId = @TermId)
   Where (@SchoolId = 0 Or S.SchoolId = @SchoolId) And S.AcademicYear = @AcademicYear And IsNull(S.IsDeleted,0) = 0 And IsNull(S.IsActive,0) = 1			
		And (@ClassId = 0 Or S.ClassId = @ClassId)
)

Select    
	Case 
		When @ReportType ='DisabilityType' Then  DisabilityType											
		When @ReportType ='Gender' Then Gender									 
		When @ReportType ='Class' Then Class
		When @ReportType ='Age' Then AgeGroup									
		When @ReportType ='IncomeGroup' Then IncomeGroup
		When @ReportType ='Siblings' Then StudentName
		When @ReportType ='Location' Then Location
	End [Label],
	Case When @ReportType ='Siblings' Then Max(Siblings)
		 Else Count(distinct StudentId) 
	End [Count]	
From Student_CTE
Group By 
     Case 
		When @ReportType ='DisabilityType' Then  DisabilityType											
		When @ReportType ='Gender' Then Gender									 
		When @ReportType ='Class' Then Class
		When @ReportType ='Age' Then AgeGroup									
		When @ReportType ='IncomeGroup' Then IncomeGroup
		When @ReportType ='Siblings' Then StudentName
		When @ReportType ='Location' Then Location
	End
End
GO


IF object_ID(N'[dbo].[sp_DeleteFamily]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteFamily]
GO
Create   Procedure [dbo].[sp_DeleteFamily]
(
@Id int
)
as

BEGIN

  -- Delete Family Data ---
	 Update Family Set IsDeleted = 1 Where Id = @Id
	 Select @Id
END
GO


IF object_ID(N'[dbo].[sp_GetStudentActivityTrackerTasksToIgnore]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentActivityTrackerTasksToIgnore]
GO
Create   Procedure [dbo].[sp_GetStudentActivityTrackerTasksToIgnore] (@StudentId INT)
AS
BEGIN
	select StudentBaseLineGoal.GoalTaskId 
	from StudentBaseLineGoal 
	where StudentBaseLineGoal.StudentId = @StudentId and IsProficient = 1 AND IsAddToTask = 0
	union
	select GoalTaskId from StudentActivityTrackerGoal
	where StudentActivityTrackerGoal.StudentId = @StudentId and Status <> 4
END
GO


IF object_ID(N'[dbo].[sp_StudentBaselineAssessmentReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_StudentBaselineAssessmentReport]
GO
Create   Procedure [dbo].[sp_StudentBaselineAssessmentReport](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
)As
Begin
	With CTE(TermDisplayOrder,[Label],Response,ResponseId,ResponseDisplayOrder,AcademicYearOrder)
	AS(
		Select 
			Case When ba.TermId = 0 Then 0 Else s.DisplayOrder End as TermDisplayOrder,
			Case When ba.TermId = 0 Then 'Initial Assessment' Else (s.[Description]+'('+ba.AcademicYear+')') End As [Label],		
			br.[name] As Response,ba.ResponseId,br.DisplayOrder As ResponseDisplayOrder,ay.DisplayOrder As AcademicYearOrder			
		From BA_Response br 
		    Left Join Student_BA_Assessment ba On br.Id =  ba.ResponseId
		    Left Join Settings ay On ba.AcademicYear = ay.[Value] And ay.[Key] = 'Academic Year'
			Left Join Settings s On ba.TermId = cast(s.[Value] as int) And s.[Key] = 'Term'			
		Where ba.StudentId = @StudentId 
			And (@AcademicYear = '0' Or  ba.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
	)
	Select [Label] As Term, Response,Count(ResponseId) As ResponseCount From CTE
	Group By [Label],TermDisplayOrder,Response,ResponseDisplayOrder,AcademicYearOrder
	Order By AcademicYearOrder Desc,TermDisplayOrder Asc, ResponseDisplayOrder Asc
End
GO


IF object_ID(N'[dbo].[sp_DeleteDistrict]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteDistrict]
GO


-- Create Stored Procedure for Deleting District
Create   Procedure [dbo].[sp_DeleteDistrict]
(
    @Id int
)
AS
BEGIN
    -- Mark the District as Deleted
    UPDATE District_LookUp 
    SET IsDeleted = 1 
    WHERE Id = @Id;
    
    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentActivityTrackerGoalByStudentActivityTrackerId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentActivityTrackerGoalByStudentActivityTrackerId]
GO
Create   Procedure [dbo].[sp_GetStudentActivityTrackerGoalByStudentActivityTrackerId](
  @StudentActivityTrackerId INT)

AS
BEGIN
	SELECT * From StudentActivityTrackerGoal where StudentActivityTrackerId = @StudentActivityTrackerId AND ISNULL(IsDeleted,0) = 0
END
GO


IF object_ID(N'[dbo].[sp_StaffGenderWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_StaffGenderWiseRpt]
GO

Create   Procedure [dbo].[sp_StaffGenderWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT DISTINCT E.Id
			,CASE 
				WHEN E.GenderId = 1
					THEN 'Male'
				WHEN E.GenderId = 2
					THEN 'Female'
				ELSE 'Transgender'
				END AS Name
		FROM Educator E
		LEFT JOIN school sh ON sh.Id = E.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--Left join ClassAcademicYearTerm cl on cl.SchoolId = sh.Id 
		--	AND cl.IsActive = 1 
		--	AND cl.IsDeleted = 0
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR E.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isNull(@GenderId, 0) = 0
				OR E.GenderId = @GenderId
				)
			AND E.IsActive = 1
			AND IsNull(E.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteDisabilityType]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteDisabilityType]
GO
Create   Procedure [dbo].[sp_DeleteDisabilityType]
(
@Id int
)
as

BEGIN
	 Update DisabilityType Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentActivityTrackerDetails]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentActivityTrackerDetails]
GO
Create   Procedure [dbo].[sp_GetStudentActivityTrackerDetails]  
    @StudentId INT  
AS  
BEGIN  
    SELECT   
	   StudentActivityTracker.[Id]
      ,StudentActivityTracker.[StudentId]
      ,StudentActivityTracker.[TermId]
      ,StudentActivityTracker.[MajorImprovements]
      ,StudentActivityTracker.[AreasToBeImprovedOnNextYear]
      ,StudentActivityTracker.[BehaviouralObservations]
      ,StudentActivityTracker.[IsDeleted]
      ,StudentActivityTracker.[CreatedBy]
      ,StudentActivityTracker.[CreatedDate]
      ,StudentActivityTracker.[UpdatedBy]
      ,StudentActivityTracker.[UpdatedDate]
      ,StudentActivityTracker.[IsFreeze]
      ,StudentActivityTracker.[ClassAcademicYearTermId]
      ,StudentActivityTracker.[PresentDays]
      ,StudentActivityTracker.[TotalDays]
      ,StudentActivityTracker.[Notes],
		ay.Name AS 'AcademicYear',
        ClassAcademicYearTerm.Name AS [ClassAcademicYearName],   
        Term.Name AS [TermName]  
    FROM   
        StudentActivityTracker  
    INNER JOIN   
        ClassAcademicYearTerm   
        ON ClassAcademicYearTerm.Id = StudentActivityTracker.ClassAcademicYearTermId  
    INNER JOIN   
        Term   
        ON Term.Id = ClassAcademicYearTerm.TermId  
	INNER JOIN   
        AcademicYear ay   
        ON ay.Id = ClassAcademicYearTerm.AcademicYearId 
    WHERE   
        StudentActivityTracker.StudentId = @StudentId  
END
GO


IF object_ID(N'[dbo].[sp_StaffExperienceRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_StaffExperienceRpt]
GO

Create   Procedure [dbo].[sp_StaffExperienceRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(3000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN
	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT DISTINCT E.Id
			,CASE 
				WHEN IsNull(E.Experience, 0) < 2
					THEN 'Fresher'
				WHEN IsNull(E.Experience, 0) BETWEEN 2
						AND 4
					THEN '2 to 4 years'
				WHEN IsNull(E.Experience, 0) BETWEEN 5
						AND 10
					THEN '5 to 10 years'
				ELSE 'Above 10 years'
				END AS Name
		FROM Educator E
		LEFT JOIN school sh ON sh.Id = E.SchoolId
			AND sh.IsActive = 1
			AND sh.IsDeleted = 0
		JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--Left join ClassAcademicYearTerm cl on cl.SchoolId = sh.ID 
		--	AND cl.IsActive = 1 
		--	ANd cl.IsDeleted = 0
		WHERE (
				Isnull(@SchoolIds, '0') = '0'
				OR E.SchoolId IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				)
			AND (
				isNull(@GenderId, 0) = 0
				OR E.GenderId = @GenderId
				)
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND E.IsActive = 1
			AND IsNull(E.IsDeleted, 0) = 0
			AND (
				@StateId = 0
				OR sh.StateId = @StateId
				)
			AND (
				isnull(@ClassIds, '0') = '0'
				OR cayt.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@ClassIds, ',')
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteDisabilitySeverity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteDisabilitySeverity]
GO
Create   Procedure [dbo].[sp_DeleteDisabilitySeverity]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update DisabilitySeverity Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStudentActivityTrackerById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStudentActivityTrackerById]
GO
Create   Procedure [dbo].[sp_GetStudentActivityTrackerById]  
(  
    @Id INT = NULL,                        -- TrackerId (Optional)  
    @StudentId INT = NULL,                  -- StudentId (Required if @Id is not provided)  
    @ClassAcademicYearTermId INT = NULL     -- ClassAcademicYearTermId (Required if @Id is not provided)  
)  
AS  
BEGIN  
    DECLARE @TrackerId INT;  
  
    -- If @Id is provided, use it as the TrackerId  
    IF @Id IS NOT NULL
    BEGIN  
        SET @TrackerId = @Id;  
    END  
    ELSE  
    BEGIN  
        -- If @Id is not provided, fetch the TrackerId using StudentId and ClassAcademicYearTermId  
        SET @TrackerId = (  
            SELECT TOP 1 Id  
            FROM StudentActivityTracker  
            WHERE StudentId = @StudentId AND ClassAcademicYearTermId = @ClassAcademicYearTermId  
        );  
    END  
    -- Fetch the main StudentActivityTracker data for the given TrackerId  
    SELECT  
        a.Id,  
        a.AcademicYear,  
        a.TermId,  
        t.Name AS TermName,  -- Corrected join here  
        a.MajorImprovements,  
        a.AreasToBeImprovedOnNextYear,  
        a.BehaviouralObservations,  
        a.ClassAcademicYearTermId,  
        a.IsDeleted,  
        a.StudentId,  
        a.IsFreeze,
		a.PresentDays,
		a.TotalDays,
		a.Notes
    FROM StudentActivityTracker a  
    INNER JOIN ClassAcademicYearTerm c ON a.ClassAcademicYearTermId = c.Id  
    INNER JOIN Term t ON t.Id = c.TermId  -- Corrected join here  
    WHERE a.Id = @TrackerId AND ISNULL(a.IsDeleted, 0) = 0;  
  
    -- Fetch Feedbacks related to the TrackerId  
    SELECT  
        Id,  
        AreaId,  
        Feedback  
    FROM StudentActivityTracker_Feedback  
    WHERE TrackerId = @TrackerId  
    ORDER BY AreaId ASC, Id ASC;  
  
    -- Fetch Short Term Goals related to the TrackerId  
    SELECT  
        Id,  
        TrackerId,  
        ShortTermGoalId,  
        HowTheGoalAchieved,  
        RecordProgress  
    FROM StudentActivityTracker_ShortTermGoals  
    WHERE TrackerId = @TrackerId  
    ORDER BY ShortTermGoalId ASC;  
  
END;
GO


IF object_ID(N'[dbo].[sp_SetBaseLineToFreeze]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SetBaseLineToFreeze]
GO
Create   Procedure [dbo].[sp_SetBaseLineToFreeze](    
    @Id int
)
AS    
BEGIN    
    UPDATE StudentBaseLine 
    SET 
        IsFreeze = 1,
        UpdatedDate = GETDATE()  
    WHERE Id = @Id;

    SELECT @@ROWCOUNT; 
END
GO


IF object_ID(N'[dbo].[sp_DeleteComplianceDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteComplianceDocumentById]
GO
Create   Procedure [dbo].[sp_DeleteComplianceDocumentById]
(
	@Id int
)
As
Begin
	Update School_Compliance_Documents Set IsActive = 0 Where Id = @Id;
	Select @Id;
End
GO


IF object_ID(N'[dbo].[sp_GetStates]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStates]
GO


Create   Procedure [dbo].[sp_GetStates]
(
    @Filter varchar(512) = null,
    @PageNumber int = 1,
    @PageSize int = 25,
    @SortBy varchar(20) = 'Id', 
    @SortDirection varchar(10) = 'desc',
    @Status bit = true,
    @CountryId int = NULL, -- Add CountryId parameter
    @Id int = 1
)
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @condition varchar(1000)
    IF (@Filter is null)
    BEGIN
        SET @condition = '%%'
    END
    ELSE
    BEGIN
        SET @condition = '%' + @Filter + '%'
    END

    IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

    SELECT COUNT(*) OVER() AS TotalRecords
          ,s.Id
          ,s.Name
          ,s.IsActive
          ,s.CountryId
		  ,c.Name as CountryName
          ,s.CreatedBy
          ,s.CreatedDate
          ,s.UpdatedBy
          ,s.UpdatedDate
          ,s.IsDeleted
    FROM State_LookUp s
	LEFT JOIN Country_LookUp c on c.Id = s.CountryId
    WHERE IsNull(s.IsDeleted, 0) = 0 
        AND IsNull(s.IsActive, 1) = @Status 
        AND (COALESCE(@CountryId, s.CountryId) = s.CountryId) -- Filter by CountryId
        AND (@Filter IS NULL OR LOWER(s.Name) LIKE LOWER(@condition))

    ORDER BY
    CASE WHEN @SortBy = 'Id' AND @SortDirection = 'asc' THEN s.Id END ASC,
    CASE WHEN @SortBy = 'Id' AND @SortDirection = 'desc' THEN s.Id END DESC,
    CASE WHEN @SortBy = 'Name' AND @SortDirection = 'asc' THEN s.Name END ASC,
    CASE WHEN @SortBy = 'Name' AND @SortDirection = 'desc' THEN s.Name END DESC,
    CASE WHEN @SortBy = 'CountryId' AND @SortDirection = 'asc' THEN s.CountryId END ASC,
    CASE WHEN @SortBy = 'CountryId' AND @SortDirection = 'desc' THEN s.CountryId END DESC,
    CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'asc' THEN s.IsActive END ASC,
    CASE WHEN @SortBy = 'IsActive' AND @SortDirection = 'desc' THEN s.IsActive END DESC,
    CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'asc' THEN s.CreatedDate END ASC,
    CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'desc' THEN s.CreatedDate END DESC

    OFFSET (@PageNumber-1)*@PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_SelectAcademicYearData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SelectAcademicYearData]
GO
Create   Procedure [dbo].[sp_SelectAcademicYearData]
    @AcademicYearId INT   
AS
BEGIN
    SELECT 
        ay.*   
    FROM 
        AcademicYear ay
    WHERE 
        ay.Id = @AcademicYearId;    
END;
GO


IF object_ID(N'[dbo].[sp_DeleteComorbidCondition]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteComorbidCondition]
GO
Create   Procedure [dbo].[sp_DeleteComorbidCondition]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update ComorbidConditions Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetStateById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetStateById]
GO


Create   Procedure [dbo].[sp_GetStateById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        State_LookUp
    WHERE 
        Id = @Id;
END
GO


IF object_ID(N'[dbo].[sp_SelectAcademicYearById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SelectAcademicYearById]
GO
Create   Procedure [dbo].[sp_SelectAcademicYearById]
    @AcademicYearId INT   
AS
BEGIN
    SELECT 
        ay.*   
    FROM 
        AcademicYear ay
    WHERE 
        ay.Id = @AcademicYearId;    
END;
GO


IF object_ID(N'[dbo].[sp_DeleteClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteClass]
GO

Create   Procedure [dbo].[sp_DeleteClass]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE Class
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE Class
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalWithLongTermsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalWithLongTermsById]
GO
Create   Procedure [dbo].[sp_GetShortTermGoalWithLongTermsById]
(
@Id int
)
AS
BEGIN
    SELECT 
	s.Id,
	s.Name,
	s.Description,
	s.MultiLanguageStr,
	s.DisplayOrder,
	s.IsActive,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate,
	s.IsDeleted,
	l.Name as LongTermGoalName

    FROM 
        ShortTermGoal s
		Join LongTermGoal l on s.LongTermGoalId = l.Id
		Where l.Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_SchoolRptGenderWise]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolRptGenderWise]
GO

Create   Procedure [dbo].[sp_SchoolRptGenderWise] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,CASE 
				WHEN sd.GenderId = 1
					THEN 'Male'
				WHEN sd.GenderId = 2
					THEN 'Female'
				ELSE 'Transgender'
				END AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 AND se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
		    AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteCity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteCity]
GO


-- Create Stored Procedure for Deleting City
Create   Procedure [dbo].[sp_DeleteCity]
(
    @Id int
)
AS
BEGIN
    -- Mark the City as Deleted
    UPDATE City_LookUp 
    SET IsDeleted = 1 
    WHERE Id = @Id;
    
    SELECT @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalWithLongTerms]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalWithLongTerms]
GO
Create   Procedure [dbo].[sp_GetShortTermGoalWithLongTerms]
AS
BEGIN
    SELECT 
	s.Id,
	s.Name,
	s.Description,
	s.MultiLanguageStr,
	s.DisplayOrder,
	s.IsActive,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate,
	s.IsDeleted,
	l.Name as LongTermGoalName

    FROM 
        ShortTermGoal s
		Join LongTermGoal l on s.LongTermGoalId = l.Id
END
GO


IF object_ID(N'[dbo].[sp_SchoolPincodeWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolPincodeWiseRpt]
GO

Create   Procedure [dbo].[sp_SchoolPincodeWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.id
			,ISNULL(sh.Pincode,'0') As Name
			--,Concat_ws(' | ', ISNULL(sh.Pincode,'0'), sh.Name) As Name  
			,st.Id AS stateid
		FROM Student sd
		INNER JOIN School sh ON sh.id = sd.schoolid
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 AND se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteBAStudentAssessment]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteBAStudentAssessment]
GO
Create   Procedure [dbo].[sp_DeleteBAStudentAssessment]
(
	@Id int,
	@AcademicYear nvarchar(20),
	@TermId int
)
AS 
BEGIN
	DELETE FROM Student_BA_Assessment 
			WHERE StudentId = @Id And 
			      AcademicYear = @AcademicYear And 
				  TermId = @TermId;
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalList]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalList]
GO
Create   Procedure [dbo].[sp_GetShortTermGoalList]
AS
BEGIN
	SELECT 
		s.Id,
		s.Name,
		s.LongTermGoalId,
		s.AreaId,
		s.DisplayOrder,
		s.IsActive,
		s.IsDeleted
	FROM ShortTermGoal s
	--left join LongTermGoal l on l.Id = s.LongTermGoalId
	WHERE s.IsActive = 1 AND s.IsDeleted = 0 
	Order by s.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_SchoolIncomeWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolIncomeWiseRpt]
GO

Create   Procedure [dbo].[sp_SchoolIncomeWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
    (SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
	Select cayt.Name FROM ClassAcademicYearTerm cayt
	JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
	Where cayt.Id IN  (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						))
	FOR XML PATH(''))
			, 1, 2, '' )



	SELECT name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.id		
			   ,IsNull((
						SELECT IL.Description
						FROM IncomeType_LookUp IL
						WHERE IL.Id = (
								SELECT Max(IncomeTypeId)
								FROM Family F JOIN Family_Student_Mapping fsm on F.Id = fsm.FamilyId and fsm.StudentId = sd.Id
								WHERE --F.StudentId = sd.Id
									 F.IsActive = 1 and F.EmergencyContact = 0
									AND IsNull(F.IsDeleted, 0) = 0
									AND IL.IsActive = 1
								--SELECT Max(IncomeTypeId)
								--FROM Family F
								--WHERE F.StudentId = sd.Id
								--	AND F.IsActive = 1
								--	AND IsNull(F.IsDeleted, 0) = 0
								--	AND IL.IsActive = 1
								)
						), 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0	
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--left JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 and cayt.IsDeleted = 0 and se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.Id
		--	AND stp.studentid = sd.Id 
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteArea]
GO
Create   Procedure [dbo].[sp_DeleteArea]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update Area Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalById]
GO
Create   Procedure [dbo].[sp_GetShortTermGoalById]
(
    @Id int
)
AS
BEGIN
    SELECT 
	Id,
	Name,
	Description,
	LongTermGoalId,
	MultiLanguageStr,
	ExternalUrl,
	FlashCardUrl,
	AreaId,
	DisplayOrder,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted
    FROM 
        ShortTermGoal
	WHERE Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_SchoolDistrictWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolDistrictWiseRpt]
GO

Create   Procedure [dbo].[sp_SchoolDistrictWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(dl.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		LEFT JOIN District_LookUp dl ON dl.id = sh.DistrictId 
			AND dl.IsActive = 1 
			AND dl.IsDeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 AND se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id 
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
		    AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerShortTermGoal]
GO

Create   Procedure [dbo].[sp_DeleteActivityTrackerShortTermGoal](
	@TrackerId int
)As
Begin
	Delete From StudentActivityTracker_ShortTermGoals Where TrackerId = @TrackerId;
End
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoal]
GO
Create   Procedure [dbo].[sp_GetShortTermGoal]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
    SELECT 
	 COUNT(*) OVER() AS TotalRecords,
	sg.*,lg.Name as LongTermGoalName

    FROM 
    ShortTermGoal sg
	join LongTermGoal lg on
	sg.LongTermGoalId =lg.Id
	Where IsNull(sg.IsDeleted, 0) = 0   And 
	      IsNull(sg.IsActive, 1) = @Status And
		 ( @Filter is null or Lower(sg.Name) Like '%'+lower(@Filter)+'%'
		  or  Lower(lg.Name) Like '%'+lower(@Filter)+'%')
		
		ORDER BY
 	 CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN sg.Id END,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN sg.Id END desc,
	    CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN sg.DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN sg.DisplayOrder END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN sg.Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN sg.Name END desc,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'asc' THEN lg.Name END,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'desc' THEN lg.Name END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_SchoolDisabilityTypRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolDisabilityTypRpt]
GO

Create   Procedure [dbo].[sp_SchoolDisabilityTypRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(dt.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN DisabilityType dt ON dt.id = sd.DisabilityTypeId
			AND dt.IsActive = 1
			AND dt.IsDeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0
		
		
		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 and se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerFeedbacks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerFeedbacks]
GO

Create   Procedure [dbo].[sp_DeleteActivityTrackerFeedbacks](
	@TrackerId int
)As
Begin
	Delete From StudentActivityTRacker_Feedback Where TrackerId = @TrackerId;
End
GO


IF object_ID(N'[dbo].[sp_GetSettingsByKey]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSettingsByKey]
GO
Create   Procedure [dbo].[sp_GetSettingsByKey](
	@Key nvarchar(25) NULL = NULL	
)AS
Begin
  Select
	s.Id,
	s.[Key],
	s.[Description],
	s.[Value],
	s.DisplayOrder,
	s.IsDeleted,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate
 From Settings s
 Where  (@Key Is Null Or Lower(s.[Key]) = Lower(@Key))   
 Order By s.[Key] Asc, s.DisplayOrder Asc
End
GO


IF object_ID(N'[dbo].[sp_SchoolDisabilityLvlRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolDisabilityLvlRpt]
GO

Create   Procedure [dbo].[sp_SchoolDisabilityLvlRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(ds.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN Disabilityseverity ds ON ds.id = sd.SeverityTypeId
			AND ds.IsActive = 1
			AND ds.IsDeleted = 0

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 and se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerDocumentById]
GO
Create   Procedure [dbo].[sp_DeleteActivityTrackerDocumentById](
 @Id int
)
As
Begin
	Update StudentActivityTracker_Documents Set IsActive = 0 Where Id= @Id;
	Select @Id;
End
GO


IF object_ID(N'[dbo].[sp_GetSettingsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSettingsById]
GO
Create   Procedure [dbo].[sp_GetSettingsById](
	@Id int NULL = NULL
)AS
Begin
  Select
	s.Id,
	s.[Key],
	s.[Description],
	s.[Value],
	s.DisplayOrder,
	s.IsDeleted,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate
 From Settings s
 Where (@Id Is Null Or s.Id = @Id)

End
GO


IF object_ID(N'[dbo].[sp_SchoolComorbidityTypRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolComorbidityTypRpt]
GO

Create   Procedure [dbo].[sp_SchoolComorbidityTypRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,IsNull(cd.Name, 'Not Assigned') AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		LEFT JOIN (
			SELECT cc.Name
				,sc.StudentId
			FROM StudentComorbidConditions sc
			INNER JOIN ComorbidConditions cc ON cc.id = sc.ComorbidId
				AND cc.IsActive = 1
				AND cc.IsDeleted = 0
			) cd ON cd.StudentId = sd.Id

		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0


		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 AND se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DeleteAcademicYearClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteAcademicYearClass]
GO
Create   Procedure [dbo].[sp_DeleteAcademicYearClass]
(
@Id int,
@DeletedBy INT = NULL
)
as
Begin

DECLARE @SchoolId INT;
    DECLARE @AcademicYearId INT;
    DECLARE @Name VARCHAR(512);

    SELECT @SchoolId = SchoolId, @AcademicYearId = AcademicYearId, @Name = Name 
    FROM ClassAcademicYearTerm 
    WHERE Id = @Id;

    -- Delete class for other terms
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE ClassAcademicYearTerm 
        SET 
            IsDeleted = 1, 
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            SchoolId = @SchoolId 
            AND AcademicYearId = @AcademicYearId 
            AND IsDeleted = 0 
            AND Name = @Name;
    END
    ELSE
    BEGIN
        UPDATE ClassAcademicYearTerm 
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            SchoolId = @SchoolId 
            AND AcademicYearId = @AcademicYearId 
            AND IsDeleted = 0 
            AND Name = @Name;
    END

    -- Delete class
    --IF @DeletedBy IS NOT NULL
    --BEGIN
    --    UPDATE ClassAcademicYearTerm 
    --    SET 
    --        IsDeleted = 1, 
    --        UpdatedBy = @DeletedBy,
    --        UpdatedDate = GETDATE()
    --    WHERE 
    --        Id = @Id;
    --END
    --ELSE
    --BEGIN
    --    UPDATE ClassAcademicYearTerm 
    --    SET 
    --        IsDeleted = 1, 
    --        UpdatedDate = GETDATE()
    --    WHERE 
    --        Id = @Id;
    --END
    
    SELECT @Id;

--Declare @SchoolId int
--Declare @AcademicYearId int
--Declare @Name varchar(512)


--SELECT @SchoolId = SchoolId, @AcademicYearId = AcademicYearId, @Name = Name From ClassAcademicYearTerm where Id = @Id;

--	-- Delete class for other terms
--	UPDATE ClassAcademicYearTerm SET 
--			IsDeleted = 1, 
--			--UpdatedBy = @UpdatedBy,
--			UpdatedDate = GETDATE()
--					WHERE SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId AND
--							--TermId = @TermId AND
--							IsDeleted = 0 AND
--							Name = @Name

--	-- Delete class
--    update ClassAcademicYearTerm set
--    IsDeleted = 1, 
--   -- UpdatedBy = @UpdatedBy,
--    UpdatedDate = GETDATE()
--    where Id = @Id;
--    select @Id;





 End
GO


IF object_ID(N'[dbo].[sp_GetSelections]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSelections]
GO
--exec sp_GetSelections 'Class',8
Create   Procedure [dbo].[sp_GetSelections]
(
@SelectionType varchar(100) null,
@SelectionId int,
@CurrentUserId int = 0
)

as
BEGIN
Declare @SelectionTable Table
(
Id int,
Name varchar(512),
Field varchar(512)
)
Declare @condition varchar(1000)
DECLARE @currentUserEmail varchar(1000)
DECLARE @classIds TABLE(Id int)


--Check if user is teacher then apply class filter assigned to the teacher
	IF (ISNULL(@CurrentUserId, 0) != 0 AND EXISTS(SELECT 1 FROM UserRoles Where UserId = @CurrentUserId AND RoleId = 3))
	BEGIN
		SELECT @currentUserEmail = Email From AspNetUsers Where Id = @CurrentUserId
		Insert INTO @classIds Select ClassId FROM Class_Teacher_Mapping ctm 
				JOIN Educator e on ctm.TeacherId = e.Id 
				JOIN Class c on ctm.ClassId = c.Id
						Where e.Email = @currentUserEmail 
						AND c.IsActive = 1 and ISNULL(c.IsDeleted,0) = 0
	END

	PRINT @currentUserEmail



if(@SelectionType = 'Country')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select c.Id, c.Name, '' as Field from Country_LookUp c Where c.IsActive = 1 and IsNULL(c.IsDeleted, 0) = 0
End

if(@SelectionType = 'State')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from State_LookUp s 
join Country_LookUp c on s.CountryId = c.Id
Where s.IsActive = 1 and s.CountryId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'City')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from City_LookUp s 
join State_LookUp c on s.StateId = c.Id
Where s.IsActive = 1 and s.StateId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'District')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select c.DistrictId As Id, d.Name, c.Name as Field  from City_LookUp c
inner join District_LookUp d on d.Id = c.DistrictId
where c.Id = @SelectionId and c.IsActive = 1 and c.IsDeleted = 0
--Insert into @SelectionTable (Id, Name, Field)
--Select s.Id, s.Name, c.Name Field from District_LookUp s 
--join City_LookUp c on s.CityId = c.Id
--Where s.IsActive = 1 and s.CityId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End
if(@SelectionType = 'DistrictAll')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select d.Id, d.Name, ''  from District_LookUp d
End
-- getTalukaFromDistrict
if(@SelectionType = 'Taluk')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from Taluk_LookUp s 
join District_LookUp c on s.DistrictId = c.Id
Where s.IsActive = 1 and s.DistrictId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End
-- getTalukaByCityId
if(@SelectionType = 'Taluk2')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select c.TalukaId As Id, t.Name, c.Name as Field  from City_LookUp c
inner join Taluk_LookUp t on t.Id = c.TalukaId
where c.Id = @SelectionId and c.IsActive = 1 and c.IsDeleted = 0
End
if(@SelectionType = 'TalukAll')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select t.Id, t.Name, ''  from Taluk_LookUp t
End
if(@SelectionType = 'Class')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.ClassName Name, ' ' as Field from Class s 
Where s.IsActive = 1 and s.SchoolId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0 
AND (IsNULL(@currentUserEmail, '') = '' OR s.Id IN (Select Id from @classIds))
End

if(@SelectionType = 'Educator')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Educator s 
Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0 --and s.SchoolId = @SelectionId
End

if(@SelectionType = 'Qualification')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from Qualification_LookUp s 
Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0--and s.SchoolId = @SelectionId
End

if(@SelectionType = 'Affiliations')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Affiliation_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Certifications')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Certification_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Facilities')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Facilities_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Grants')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Grants_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Schools')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, '' as Field from School s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
End

--if(@SelectionType = 'Class')
--Begin 
--Insert into @SelectionTable (Id, Name, Field)
--Select s.Id, s.ClassName, '' as Field from Class s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
--End
if(@SelectionType = 'Therapy')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.TherapyName, '' as Field from Therapy_LookUp s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
End
if(@SelectionType = 'Area')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Area s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End	
if(@SelectionType = 'LongTerm')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from LongTermGoal s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End	
if(@SelectionType = 'ShortTerm')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from ShortTermGoal s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.LongTermGoalId = @SelectionId
End	
if(@SelectionType = 'DisabilityTyp')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from DisabilityType s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End	
if(@SelectionType = 'OccupationType')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from OccupationMaster s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End	
if(@SelectionType = 'Activelanguages')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from LanguageMaster s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End	
if(@SelectionType = 'NiepidClasss')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder As Field from NiepidClass s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End	
if(@SelectionType = 'AcademicYear')
Begin 
Select s.Id, s.Name, '' AS Field from AcademicYear s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.SchoolId = @SelectionId
End	
if(@SelectionType = 'Term')
Begin 
Select s.Id, s.Name, '' AS Field from Term s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.AcademicYearId = @SelectionId
End	
if(@SelectionType = 'ClassAcademicYearTerm')
Begin 
Select s.Id, s.Name, '' AS Field from ClassAcademicYearTerm s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.TermId = @SelectionId
End	
if(@SelectionType = 'ClassAcademicYearTermFor1stTermFromAcademicYear')
Begin 
Select s.Id, s.Name, '' AS Field from ClassAcademicYearTerm s 
JOIN Term t on s.TermId = t.Id AND t.Name = 'Term 1'
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.AcademicYearId = @SelectionId
End	
if(@SelectionType = 'DisabilitySeverity')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from DisabilitySeverity s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End	
if(@SelectionType = 'ComorbidCondition')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, s.DisplayOrder as Field from ComorbidConditions s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 
End
if(@SelectionType = 'Role')
Begin 
Select s.Id, s.Name, '' AS Field from Role s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.RoleTypeId = @SelectionId and (@SelectionId = 1 or IsSystemRole !=1) 
End	
if(@SelectionType = 'ReportAcademicYear')
Begin 
Insert into @SelectionTable (Id,Name)
Select distinct 3,ay.Name from AcademicYear ay 
Where ay.IsActive = 1  and IsNULL(ay.IsDeleted, 0) = 0 
End
    if(@SelectionType = 'Qualification' OR @SelectionType = 'DisabilityTyp' OR @SelectionType = 'OccupationType' OR @SelectionType = 'Activelanguages' OR @SelectionType = 'DisabilitySeverity'
	OR @SelectionType = 'ComorbidCondition' OR @SelectionType = 'NiepidClasss')
	Begin
	Select Id,Name, Cast(Field as int)Field from @SelectionTable ORDER BY Field   
	End
	else
	Select Id,Name,Field from @SelectionTable 
    ORDER BY Name asc


END
GO


IF object_ID(N'[dbo].[sp_SchoolAgeWiseRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_SchoolAgeWiseRpt]
GO

Create   Procedure [dbo].[sp_SchoolAgeWiseRpt] (
	@AcademicYear NVARCHAR(25)
	,@StateId INT = 0
	,@SchoolIds VARCHAR(2000) NULL
	,@GenderId INT = 0
	,@ClassIds VARCHAR(3000) NULL
	)
AS
BEGIN

	-- Based on the class id of 1st term we are getting class name and based on class name we are getting class id of term 1 and term 2
	SELECT @ClassIds =STUFF( 
		(SELECT ', ' + CAST(Id AS NVARCHAR(5)) FROM ClassAcademicYearTerm Where Name IN (
		Select cayt.Name FROM ClassAcademicYearTerm cayt
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id and ay.Name = @AcademicYear
		Where cayt.Id IN  (
							SELECT cast(value AS INT)
							FROM STRING_SPLIT(@ClassIds, ',')
							))
		FOR XML PATH(''))
				, 1, 2, '' )


	SELECT Name AS [label]
		,count(isnull(id, 0)) AS [Count]
	FROM (
		SELECT distinct sd.Id
			,CASE 
				WHEN (datediff(year, sd.DOB, getdate()) < 11)
					THEN '05 to 10'
				WHEN (datediff(year, sd.DOB, getdate()) < 16)
					THEN '10 to 15'
				ELSE '15 And Above'
				END AS Name
		FROM school sh
		INNER JOIN student sd ON sd.schoolid = sh.id
			AND sd.isactive = 1
			AND sd.isdeleted = 0
		--INNER JOIN AcademicYear ay ON ay.SchoolId = sh.Id 
		--    AND ay.IsActive = 1 
		--	AND ay.IsDeleted = 0
		INNER JOIN state_lookup st ON st.id = sh.stateid
			AND st.isactive = 1
			AND st.isdeleted = 0
		
		JOIN StudentClassEnrolment sce on sd.Id = sce.StudentId
		JOIN ClassAcademicYearTerm cayt on cayt.Id = sce.ClassAcademicYearTermId
							AND cayt.IsActive = 1 
							AND cayt.IsDeleted = 0
		JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
							 AND ay.IsActive = 1 
							AND ay.IsDeleted = 0

		
		--LEFT JOIN (
		--	SELECT cayt.id
		--		,se.studentid
		--		,cayt.schoolid
		--	FROM StudentClassEnrolment se
		--	INNER JOIN ClassAcademicYearTerm cayt ON cayt.Id = se.ClassAcademicYearTermId
		--		AND cayt.isActive = 1 and se.IsCurrentActive = 1
		--	) stp ON stp.schoolid = sh.id
		--	AND stp.studentid = sd.Id
		WHERE sh.isactive = 1
			AND sh.isdeleted = 0
			AND (ISNULL(@AcademicYear,'0') = '0' OR ay.Name = @AcademicYear)
			AND (
				isnull(@stateid, 0) = 0
				OR st.id = @stateid
				)
			AND (
				isnull(@GenderId, 0) = 0
				OR sd.genderId = @GenderId
				)
			AND (
				Isnull(@SchoolIds, '0') = '0'
				OR sh.Id IN (
					SELECT cast(value AS INT)
					FROM STRING_SPLIT(@SchoolIds, ',')
					)
				AND (
					isnull(@ClassIds, '0') = '0'
					OR cayt.Id IN (
						SELECT cast(value AS INT)
						FROM STRING_SPLIT(@ClassIds, ',')
						)
					)
				)
		) cd
	GROUP BY name
	ORDER BY [Count] DESC
END
GO


IF object_ID(N'[dbo].[sp_DashBoardStaffRpts]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DashBoardStaffRpts]
GO
Create   Procedure [dbo].[sp_DashBoardStaffRpts](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),	
	@StateId int = 0,
	@SchoolIds varchar(3000) null,
	@GenderId int = 0,
	@ClassIds varchar(2000) null,
	@ReportGroup varchar(15)
)As
Begin
   If(@ReportGroup = 'staff')
     Begin
	WITH Teachers(TeacherId,Gender,Experience,Education)
			As(
				Select				    
					distinct E.Id As TeacherId,
					Case 
						When E.GenderId = 1 Then 'Male'
						When E.GenderId = 2 Then 'Female'
					    Else 'Transgender'
					End As Gender,
					Case When IsNull(E.Experience,0) < 2 Then 'Fresher'
					     When IsNull(E.Experience,0) between 2 and 5 Then '2 to 5 years'
					     When IsNull(E.Experience,0) between 5 and 10 Then '5 to 10 years'
						 Else '10 years and above'
					End Experience,
					Q.[Name] As Education
				From Educator  E
				left join school sh on E.SchoolId = sh.Id and sh.IsActive = 1 and sh.IsDeleted = 0
				Left Join Qualification_LookUp Q On E.Qualification = Q.Id And E.Qualification Is Not Null
				--Left join (select EducatorId,ClassId,SchoolId from (select ec.EducatorId,ct.Id as ClassID,ct.SchoolId, RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId 
				--	from ClassAcademicYearTerm ct 
				--	inner join EducatorClassEnrolment ec on ec.ClassAcademicYearTermId = ct.Id
				--	and IsNull(ct.IsDeleted, 0) = 0) T 
				--	where T.RankId = 1 )ct on ct.EducatorId = E.Id and ct.SchoolId = E.SchoolId

				JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
				JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
				JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0

				Where (Isnull(@SchoolIds,'0') = '0' OR E.SchoolId in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ',')))
				AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
				And(isNull(@GenderId,0) = 0 or E.GenderId = @GenderId)
				And E.IsActive = 1 And IsNull(E.IsDeleted,0) = 0
				And (@StateId = 0 or sh.StateId = @StateId)
				--and (isnull(@ClassIds, '0') =  '0' OR ct.classid in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
				and (isnull(@ClassIds, '0') =  '0' OR cayt.Id in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
			)
			Select 			   
				Case When @ReportType = 'StaffByGender' Then Gender
					 When @ReportType = 'ExperienceStaff' Then Experience
					 When @ReportType = 'StaffRptEducation' Then Education
				End [Label],
				Count(distinct TeacherId) [Count]
			From Teachers
			Group By 
					Case When @ReportType = 'StaffByGender' Then Gender
						 When @ReportType = 'ExperienceStaff' Then Experience
						 When @ReportType = 'StaffRptEducation' Then Education
					End	
			Order by [Count] desc
	 End
   Else
     Begin
	 WITH Teachers(TeacherId,Gender,Experience,Education)
			As(
				Select				    
					distinct E.Id As TeacherId,
					Case 
						When E.GenderId = 1 Then 'Male'
						When E.GenderId = 2 Then 'Female'
					    Else 'Transgender'
					End As Gender,
					Case When IsNull(E.Experience,0) < 2 Then 'Fresher'
					     When IsNull(E.Experience,0) between 2 and 5 Then '2 to 5 years'
					     When IsNull(E.Experience,0) between 5 and 10 Then '5 to 10 years'
						 Else '10 years and above'
					End Experience,
					Q.[Name] As Education
				From Educator  E
				left join school sh on E.SchoolId = sh.Id and sh.IsActive = 1 and sh.IsDeleted = 0
				Left Join Qualification_LookUp Q On E.Qualification = Q.Id And E.Qualification Is Not Null
				--inner join ClassAcademicYearTerm cay on cay.SchoolId = sh.id 
				--left join Class_Teacher_Mapping ct on ct.classid = cay.id

				JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
				JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
				JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0

				Where (Isnull(@SchoolIds,'0') = '0' OR E.SchoolId in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ',')))
				AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
				And(isNull(@GenderId,0) = 0 or E.GenderId = @GenderId)
				And E.IsActive = 1 And IsNull(E.IsDeleted,0) = 0
				And (@StateId = 0 or sh.StateId = @StateId)
				and (isnull(@ClassIds, '0') =  '0' OR cayt.NiepidClassId in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
			)
			Select 			   
				Case When @ReportType = 'StaffByGender' Then Gender
					 When @ReportType = 'ExperienceStaff' Then Experience
					 When @ReportType = 'StaffRptEducation' Then Education
				End [Label],
				Count(distinct TeacherId) [Count]
			From Teachers
			Group By 
					Case When @ReportType = 'StaffByGender' Then Gender
						 When @ReportType = 'ExperienceStaff' Then Experience
						 When @ReportType = 'StaffRptEducation' Then Education
					End	
			Order by [Count] desc
	 End
End
GO


IF object_ID(N'[dbo].[sp_GetSchoolUsers1]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSchoolUsers1]
GO
Create   Procedure [dbo].[sp_GetSchoolUsers1]
(
@Filter varchar(512) = null,
@PageNumber int = 1,
@PageSize int = 25,
@SortBy varchar(20) = 'Id', 
@SortDirection varchar(10) = 'asc',
@Status bit = true,
@RoleName nvarchar(512) = null,
@SchoolId int = null
)
as

Begin

--IF (ISNULL(@IsSchoolUserList,0) = 0)
--BEGIN 
--	select  COUNT(*) OVER() AS TotalRecords,s.Id,s.FirstName,s.LastName,s.Email,s.Phone,s.SchoolId, 
--	rr.Id RoleId,rr.Name RoleName,s.EmailConfirmed from AspNetUsers s
--	join UserRoles r on s.Id = r.UserId
--	join Role rr on r.RoleId = rr.Id
--	where s.SchoolId = @SchoolId and (rr.Name = @RoleName OR @RoleName is null) AND IsNull(s.IsDeleted, 0) = 0 

--END
--ELSE
--BEGIN
--	select  COUNT(*) OVER() AS TotalRecords,s.Id,s.FirstName,s.LastName,s.Email,s.Phone,s.SchoolId, 
--	rr.Id RoleId,rr.Name RoleName,s.EmailConfirmed from AspNetUsers s
--	join UserRoles r on s.Id = r.UserId
--	join Role rr on r.RoleId = rr.Id
--	where (s.SchoolId = @SchoolId or ISNULL(@SchoolId,0) = 0) AND (s.SchoolId is not null) and (rr.Name = @RoleName OR @RoleName is null) AND IsNull(s.IsDeleted, 0) = 0 

--END


SET NOCOUNT ON;
Declare @condition varchar(1000)
if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' +Trim(@Filter) + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

select COUNT(*) OVER() AS TotalRecords,
    u.Id,u.FirstName,u.LastName,u.SchoolId, r.Name RoleName,r.Id RoleId,
	u.Email,u.EmailConfirmed,u.Phone, u.LastLoginDate,u.CreatedDate, 
	u.IsActive from AspNetUsers u
	join UserRoles ur on u.Id = ur.UserId
	join Role r on r.Id = ur.RoleId
	Where u.SchoolId IS NOT NULL AND (u.SchoolId = @SchoolId or ISNULL(@SchoolId,0) = 0)
	AND IsNULL(u.IsActive, 1) = @Status and IsNULL(u.IsDeleted,0) = 0 
	and ((@condition = '%%' OR u.FirstName Like  @condition OR u.LastName Like @condition
	      OR r.Name Like @condition OR u.CreatedDate Like @condition)
		  AND r.IsSystemRole = 0
		  AND (@RoleName is null OR r.Name = @RoleName))
	ORDER BY 
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN u.Id END asc,
	CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN u.Id END desc,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'asc' THEN u.FirstName END,
	CASE WHEN @SortBy = 'FirstName' and @SortDirection = 'desc' THEN u.FirstName END desc,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'asc' THEN u.LastName END,
	CASE WHEN @SortBy = 'LastName' and @SortDirection = 'desc' THEN u.LastName END desc,
	CASE WHEN @SortBy = 'Email' and @SortDirection = 'asc' THEN u.Email END,
	CASE WHEN @SortBy = 'Email' and @SortDirection = 'desc' THEN u.Email END desc,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'asc' THEN u.Phone END,
	CASE WHEN @SortBy = 'Phone' and @SortDirection = 'desc' THEN u.Phone END desc,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'asc' THEN r.Name END,
	CASE WHEN @SortBy = 'RoleName' and @SortDirection = 'desc' THEN r.Name END desc,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN u.IsActive END,
	CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN u.IsActive END desc,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN u.CreatedDate END,
	CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN u.CreatedDate END desc

	OFFSET (@PageNumber-1)*@PageSize ROWS
	FETCH NEXT @PageSize ROWS ONLY


End
GO


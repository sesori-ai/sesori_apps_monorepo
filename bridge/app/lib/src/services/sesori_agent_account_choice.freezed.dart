// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_account_choice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriAgentAccountChoice {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentAccountChoice);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentAccountChoice()';
}


}





/// @nodoc


class SesoriAgentKeepAccount implements SesoriAgentAccountChoice {
  const SesoriAgentKeepAccount();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentKeepAccount);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentAccountChoice.keep()';
}


}




/// @nodoc


class SesoriAgentNamedAccount implements SesoriAgentAccountChoice {
  const SesoriAgentNamedAccount({required this.accountId});
  

 final  String accountId;




@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentNamedAccount&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accountId);
}

@override
String toString() {
    return 'SesoriAgentAccountChoice.named(accountId: $accountId)';
}


}




/// @nodoc


class SesoriAgentComputerLogin implements SesoriAgentAccountChoice {
  const SesoriAgentComputerLogin();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentComputerLogin);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentAccountChoice.computerLogin()';
}


}




// dart format on

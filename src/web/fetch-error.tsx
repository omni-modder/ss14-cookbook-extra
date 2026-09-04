import { ReactElement } from 'react';

export interface FetchErrorProps {
  message: string;
}

export const FetchError = ({ message }: FetchErrorProps): ReactElement => {
  return <>
    <p>{message} :(</p>
    <p>
      It may help to reload the page. If the problem persists, try again later.
    </p>
  </>;
}
